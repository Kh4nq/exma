"""PostgreSQL integration tests for Item Search, Price History & Monthly Stats (TC-33..TC-35, BE6)."""

from __future__ import annotations

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def test_search_ranking_filters_and_invalid_ranges_422(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.sr@example.com", display_name="An")

    for title, merchant, pdate, item_name, unit, price in [
        ("Cà phê 1", "Highlands", "2026-11-02", "Cà phê đen", "ly", 30000),
        ("Cà phê 2", "Phúc Long", "2026-11-05", "Cà phê đen đá", "ly", 35000),
        ("Cà phê 3", "Trung Nguyên", "2026-11-08", "Cà phê đen", "túi", 120000),
    ]:
        b = assert_ok_envelope(
            client.post(
                "/api/v1/bills",
                headers=auth_headers(an_tok),
                json={
                    "title": title,
                    "merchant_name": merchant,
                    "purchase_date": pdate,
                    "scope": "PERSONAL",
                    "items": [
                        {
                            "name": item_name,
                            "unit": unit,
                            "unit_price_vnd": price,
                            "quantity": "1",
                            "category_code": "FOOD_DRINK",
                            "beneficiary_ids": [an.id],
                        }
                    ],
                },
            ),
            201,
        )
        assert_ok_envelope(
            client.post(
                f"/api/v1/bills/{b['id']}/confirm",
                headers=auth_headers(an_tok),
                json={"expected_version": b["version"]},
            ),
            200,
        )

    # Unaccented search ranks exact match ("ca phe den") tier 1 above prefix ("ca phe den da")
    res = assert_ok_envelope(
        client.get("/api/v1/items/search?q=ca%20phe%20den", headers=auth_headers(an_tok)),
        200,
    )
    assert res["normalized_query"] == "ca phe den"
    assert len(res["items"]) == 3
    assert res["items"][0]["match_tier"] == 1
    assert res["items"][-1]["name"] == "Cà phê đen đá"

    # Reversed date range or price range -> 422 VALIDATION_ERROR
    assert_error_envelope(
        client.get(
            "/api/v1/items/search?from_date=2026-11-10&to_date=2026-11-01",
            headers=auth_headers(an_tok),
        ),
        422,
        "VALIDATION_ERROR",
    )
    assert_error_envelope(
        client.get(
            "/api/v1/items/search?min_unit_price_vnd=50000&max_unit_price_vnd=10000",
            headers=auth_headers(an_tok),
        ),
        422,
        "VALIDATION_ERROR",
    )


def test_price_history_separates_units_and_monthly_stats_excludes_cancelled(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.st@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh.st@example.com", display_name="Bình")

    # Two units for "Cà phê đen": ly (20k) and túi (120k)
    for title, pdate, unit, price in [
        ("Mua ly", "2026-11-05", "ly", 20000),
        ("Mua túi", "2026-11-08", "túi", 120000),
    ]:
        b = assert_ok_envelope(
            client.post(
                "/api/v1/bills",
                headers=auth_headers(an_tok),
                json={
                    "title": title,
                    "purchase_date": pdate,
                    "scope": "PERSONAL",
                    "items": [
                        {
                            "name": "Cà phê đen",
                            "unit": unit,
                            "unit_price_vnd": price,
                            "quantity": "1",
                            "category_code": "FOOD_DRINK",
                            "beneficiary_ids": [an.id],
                        }
                    ],
                },
            ),
            201,
        )
        assert_ok_envelope(
            client.post(
                f"/api/v1/bills/{b['id']}/confirm",
                headers=auth_headers(an_tok),
                json={"expected_version": b["version"]},
            ),
            200,
        )

    ph = assert_ok_envelope(
        client.get("/api/v1/items/price-history?normalized_name=ca%20phe%20den", headers=auth_headers(an_tok)),
        200,
    )
    units = {g["unit"]: g["latest_unit_price_vnd"] for g in ph["unit_groups"]}
    assert units == {"ly": 20000, "túi": 120000}

    # Add a DIRECT bill 200k (An 100k, Bình 100k) -> total_advanced=340k, total_spent=240k
    b_dir = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Ăn chung",
                "purchase_date": "2026-11-09",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Lẩu",
                        "unit": "nồi",
                        "unit_price_vnd": 200000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id, binh.id],
                    }
                ],
            },
        ),
        201,
    )
    b_dir_conf = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{b_dir['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": b_dir["version"]},
        ),
        200,
    )

    stats = assert_ok_envelope(
        client.get("/api/v1/stats/monthly?month=2026-11", headers=auth_headers(an_tok)),
        200,
    )
    assert stats["total_spent_vnd"] == 240000
    assert stats["total_advanced_vnd"] == 340000
    assert len(stats["recent_months"]) == 4
    assert len(stats["by_category"]) >= 1
    assert len(stats["source_bills"]) == 3

    # Cancel DIRECT bill -> stats drop back to 140k
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{b_dir['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": b_dir_conf["version"], "reason": "Hủy thử"},
        ),
        200,
    )
    stats_after = assert_ok_envelope(
        client.get("/api/v1/stats/monthly?month=2026-11", headers=auth_headers(an_tok)),
        200,
    )
    assert stats_after["total_spent_vnd"] == 140000

    # Invalid year < 1970 -> 422
    assert_error_envelope(
        client.get("/api/v1/stats/monthly?month=0000-01", headers=auth_headers(an_tok)),
        422,
        "VALIDATION_ERROR",
    )


def test_price_history_unit_filter_and_monthly_items_breakdown(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.mi@example.com", display_name="An")
    for unit, price in [("ly", 25000), ("túi", 150000)]:
        b = assert_ok_envelope(
            client.post(
                "/api/v1/bills",
                headers=auth_headers(an_tok),
                json={
                    "title": f"Mua {unit}",
                    "purchase_date": "2026-11-10",
                    "scope": "PERSONAL",
                    "items": [
                        {
                            "name": "Cà phê đen",
                            "unit": unit,
                            "unit_price_vnd": price,
                            "quantity": "1",
                            "category_code": "FOOD_DRINK",
                            "beneficiary_ids": [an.id],
                        }
                    ],
                },
            ),
            201,
        )
        assert_ok_envelope(
            client.post(
                f"/api/v1/bills/{b['id']}/confirm",
                headers=auth_headers(an_tok),
                json={"expected_version": b["version"]},
            ),
            200,
        )

    ph_ly = assert_ok_envelope(
        client.get(
            "/api/v1/items/price-history?normalized_name=ca%20phe%20den&unit=ly",
            headers=auth_headers(an_tok),
        ),
        200,
    )
    assert len(ph_ly["unit_groups"]) == 1
    assert ph_ly["unit_groups"][0]["unit"] == "ly"

    items_out = assert_ok_envelope(
        client.get(
            "/api/v1/stats/monthly/items?month=2026-11&category_code=FOOD_DRINK",
            headers=auth_headers(an_tok),
        ),
        200,
    )
    assert len(items_out["items"]) == 2
    assert items_out["total_spent_vnd"] == 175000


def test_search_merchant_category_and_price_filters(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.flt@example.com", display_name="An")
    b = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Siêu thị",
                "merchant_name": "Co.opmart",
                "purchase_date": "2026-11-11",
                "scope": "PERSONAL",
                "items": [
                    {
                        "name": "Sữa tươi",
                        "unit": "hộp",
                        "unit_price_vnd": 35000,
                        "quantity": "2",
                        "category_code": "GROCERIES",
                        "beneficiary_ids": [an.id],
                    },
                    {
                        "name": "Nước ngọt",
                        "unit": "lon",
                        "unit_price_vnd": 12000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    },
                ],
            },
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{b['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": b["version"]},
        ),
        200,
    )

    res = assert_ok_envelope(
        client.get(
            "/api/v1/items/search?merchant=co.op&category_code=GROCERIES&min_unit_price_vnd=30000&max_unit_price_vnd=40000",
            headers=auth_headers(an_tok),
        ),
        200,
    )
    assert len(res["items"]) == 1
    assert res["items"][0]["name"] == "Sữa tươi"

    # Punctuation-only query must return 0 items instead of matching everything
    punct_res = assert_ok_envelope(
        client.get("/api/v1/items/search?q=!!!---", headers=auth_headers(an_tok)),
        200,
    )
    assert punct_res["items"] == []
    assert punct_res["pagination"]["total"] == 0

    stats = assert_ok_envelope(
        client.get("/api/v1/stats/monthly?month=2026-11", headers=auth_headers(an_tok)),
        200,
    )
    by_cat = {c["category_code"]: c["display_name"] for c in stats["by_category"]}
    assert by_cat.get("GROCERIES") == "Đi chợ"
