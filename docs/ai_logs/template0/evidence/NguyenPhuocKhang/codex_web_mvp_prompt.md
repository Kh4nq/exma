# Build a Functional Full-Stack MVP from Software Engineering Diagrams

You are acting as a senior full-stack software engineer, software architect, and UI/UX designer.

Your task is to **design, implement, run, and validate a complete functional MVP** of an expense management and collaborative bill-splitting application.

This is a university Software Engineering project. The application will be demonstrated to our team to validate our understanding of the business requirements and system design before formal implementation.

**Your goal is NOT to build a static mockup, landing page, or disconnected collection of screens. Build a real, locally runnable application with persistent data, working interactions, and correct business logic.**

Work autonomously in the current repository.

---

# 1. Read and Analyze the Reference Diagrams

The project root contains an extracted folder named SE_Expense_Management_All_3_Diagrams. Inspect all .drawio files inside this folder directly. No ZIP extraction is needed.

The archive contains three categories of diagrams:

1. **Activity Diagrams:** Bill creation, item allocation, collaborative confirmation, group settlement.
2. **Entity–Relationship Diagrams:** Core data model, invitations and claims, settlement data.
3. **Architecture Diagrams:** Overall system architecture and responsibilities of the major components.

Draw.io files are XML-based. Parse their actual XML, including the diagram pages, shapes, connections, labels, and relationships. Do not rely exclusively on filenames or preview images.

Before coding:

- Identify the principal entities and their relationships.
- Understand the primary user journeys.
- Identify the important business rules.
- Compare the diagrams and note inconsistencies.
- Translate the diagrams into an implementable system design.

Create:

- `docs/IMPLEMENTATION_PLAN.md`
- `docs/BUSINESS_RULES.md`
- `docs/ASSUMPTIONS.md`

The diagrams are design references, not a requirement to implement every entity or advanced feature immediately.

If there are conflicting interpretations, prioritize:

1. The explicit business rules defined in this prompt.
2. The Activity Diagrams.
3. The ERDs.
4. The Architecture Diagrams.
5. Your reasonable engineering judgment.

Document any necessary simplifications and proceed without unnecessary clarification.

---

# 2. Product Vision

Build a modern personal and collaborative expense management application.

Each user has an independent account and can:

- Track their personal expenses.
- Create bills with multiple items.
- Assign bill items to different users.
- Participate in shared expense groups.
- Claim their own items from shared bills.
- Review and confirm allocated expenses.
- Track outstanding balances.
- Accumulate multiple bills before settlement.
- Settle a group by calculating net balances across unsettled bills.

The central product concept is:

**A single bill can be paid by one user while its items and costs belong to multiple users. The application must accurately distinguish money paid from expenses actually consumed.**

For example, if A pays 300,000 VND for a bill shared equally by A, B, and C:

- A paid 300,000 VND.
- A consumed 100,000 VND.
- B consumed 100,000 VND.
- C consumed 100,000 VND.

The application must track these values correctly without duplicating the bill across accounts.

---

# 3. Recommended Technology Stack

Prioritize local development simplicity and maintainability.

Use:

- Next.js with App Router
- TypeScript
- React
- Tailwind CSS
- shadcn/ui
- Prisma ORM
- SQLite for the local MVP
- Zod for input validation
- A secure session-based authentication solution
- Recharts if charts materially improve the dashboard

Prefer a **modular monolith** rather than microservices.

Organize the backend by business domains:

- Authentication and Users
- Personal Expenses
- Bills and Allocations
- Groups and Membership
- Invitations and Claims
- Debt and Settlement
- Expense Analytics

Use server-side business logic with clearly separated responsibilities.

Do not introduce unnecessary infrastructure such as Docker, Redis, message brokers, vector databases, or external AI services.

Use compatible, stable dependency versions and verify that the project builds successfully.

---

# 4. MVP Functional Requirements

## 4.1 Authentication and Accounts

Implement:

- User registration.
- User login/logout.
- Persistent authenticated sessions.
- User profile information.
- Basic account settings.

Create three demo accounts:

- User A: An
- User B: Bình
- User C: Chi

Provide documented development-only demo credentials.

Optionally implement a convenient demo account switcher, but only behind an explicit development/demo configuration. It must not bypass authentication in production.

Different accounts must access their own personal expenses while sharing only the appropriate group data.

## 4.2 Personal Expense Management

Users should be able to:

- Add a personal expense manually.
- View their personal transaction history.
- Edit or delete eligible manually entered expenses.
- Categorize expenses.
- Filter transactions by date and category.
- View monthly expense summaries.
- See expenses originating from shared bills.

Important:

Personal spending must be based on the user's allocated consumption amount, NOT the total amount they advanced for everyone.

Keep personal manual transactions separate from shared bill allocations to prevent double counting.

## 4.3 Bill Management

Implement bill creation with manual item entry.

A bill contains:

- Merchant or title.
- Date.
- Payer.
- Optional group.
- Currency (VND for this MVP).
- Multiple items.
- Quantity, unit price, and item total.
- Optional tax, fees, or discounts if practical.
- Total amount.
- Status.

A bill can exist independently without belonging to a group.

The payer defaults to the creator and must not be arbitrarily changed after bill creation.

For the MVP, assume one payer per bill.

Support meaningful bill states, such as:

- DRAFT
- OPEN
- LOCKED
- SETTLED
- VOID, if needed

Use a review/confirmation state only if necessary.

Allow users to add, edit, and remove items while the bill is editable.

**Do not implement OCR yet.**

Instead, provide a functional manual entry form and an OCR entry point marked clearly as "Coming Soon".

Do not simulate real OCR extraction.

## 4.4 Item Allocation

This is one of the most important features.

A bill item may belong to:

- One user.
- Multiple users with equal shares.
- Multiple users with custom proportions or amounts.

Examples:

- A orders coffee worth 40,000 VND.
- B orders noodles worth 60,000 VND.
- A and B share a dish worth 100,000 VND.

The system must calculate each person's exact responsibility.

Support:

1. Direct assignment by the bill owner.
2. Self-claiming an item through a shared bill invitation.

For direct assignment:

- The owner proposes an allocation.
- The assigned user must accept it before it becomes final.

For self-claiming:

- The user selects their item.
- The bill owner approves or rejects the claim.
- An approved self-claim counts as that user's agreement.

Prevent unapproved claims or direct assignments from silently creating confirmed debts.

Only authorized participants can review relevant allocations.

Before locking the bill:

- Every item must be fully allocated.
- All required confirmations must be complete.
- The sum of allocated amounts must equal the bill total.
- There must be no unresolved conflicts.

Use integer VND amounts rather than floating-point calculations.

Handle rounding deterministically so allocations always reconcile exactly.

## 4.5 Groups and Invitations

Users should be able to:

- Create groups.
- Set group names and descriptions.
- Invite other users.
- Join groups through a valid invitation.
- View group members.
- View group bills.
- View each member's outstanding balance.

Examples of group purposes:

- Trip
- Family
- Friends
- Shared living expenses

Accounts do NOT have to become permanent friends before sharing a bill.

Group membership and invitations should be sufficient for the MVP.

Support inviting existing demo accounts conveniently.

Invitation links or tokens must have appropriate authorization and expiration handling.

A group can contain many bills and can perform multiple settlement rounds.

## 4.6 Collaborative Bill Interaction

Demonstrate the following interaction:

1. A creates a group containing A, B, and C.
2. A creates a shared bill.
3. A assigns items or shares a claim link.
4. B logs into their account.
5. B sees a pending request or available bill.
6. B accepts their assignment or claims an item.
7. A approves self-claims when necessary.
8. The system finalizes the allocations.
9. A locks the bill.
10. Each member can see the correct expense contribution in their account.

This flow must work with real database updates.

Do not implement it as a fake frontend-only animation.

## 4.7 Debt Tracking and Group Settlement

This is another critical feature.

**Bills should accumulate before group settlement.**

Do not automatically settle a bill immediately after it is locked.

Each group can contain multiple locked but unsettled bills.

The system should display provisional balances before settlement.

When a group administrator initiates settlement:

1. Gather eligible, locked, unsettled bills.
2. Calculate how much each user paid.
3. Calculate how much each user consumed.
4. Compute each user's net balance:

   `net = total_paid - total_consumed`

5. Calculate proposed transfers between debtors and creditors.
6. Display a settlement preview.
7. Require confirmation before creating the settlement.
8. Create a settlement record associated with the included bills.
9. Track payment confirmation statuses.
10. Mark the settlement completed when every required transfer is confirmed.

Settlement should minimize unnecessary transfers using an appropriate deterministic greedy approach.

Do not claim the greedy solution always produces the mathematical minimum number of transfers.

Support transfer states such as:

- PENDING
- MARKED_PAID
- CONFIRMED

The payer/debtor marks a transfer as paid, and the recipient confirms receiving it.

**Do not integrate actual banking or money transfers.**

Important invariants:

- The net balances of all participants sum to zero.
- Each included bill can belong to only one settlement round.
- A settlement cannot silently include incomplete or already-settled bills.
- Settled records must not be mutated.
- New bills can be accumulated for a later settlement.
- Cancelling or retrying an operation must not duplicate debt or transfers.
- Settlement confirmation should be transactionally consistent.

Use a `SettlementBill` relationship or an equivalent explicit mechanism to track exactly which bills belong to each settlement.

---

# 5. Essential End-to-End Demo Scenario

Seed a group called:

**"Đà Lạt Trip — Demo"**

Members:

- An (A)
- Bình (B)
- Chi (C)

Create two locked but unsettled bills:

### Bill 1 — Breakfast

Payer: A

Total: 300,000 VND

Allocation:

- A: 100,000 VND
- B: 100,000 VND
- C: 100,000 VND

### Bill 2 — Lunch

Payer: B

Total: 150,000 VND

Allocation:

- A: 50,000 VND
- B: 50,000 VND
- C: 50,000 VND

Expected aggregated balances:

| User | Paid | Consumed | Net |
|---|---:|---:|---:|
| A | 300,000 | 150,000 | +150,000 |
| B | 150,000 | 150,000 | 0 |
| C | 0 | 150,000 | -150,000 |

Expected settlement:

**C transfers 150,000 VND to A.**

The demo must let the presenter:

- Open the group.
- Inspect both bills.
- Show the aggregated balances.
- Click "Tất toán".
- Preview the settlement.
- Confirm the settlement.
- Log in as C to mark the transfer paid.
- Log in as A to confirm receipt.
- See the settlement completed.

Also provide an easy way to restore the seed data through a documented local CLI command.

Do not expose an unauthenticated public reset endpoint.

---

# 6. UI/UX Requirements

The frontend should look like a polished modern financial SaaS product, not an admin CRUD scaffold.

Design a responsive Vietnamese-language interface with:

- Clean typography.
- Consistent spacing and visual hierarchy.
- Modern cards and layouts.
- Subtle interactions and transitions.
- Accessible forms and dialogs.
- Proper loading, empty, error, and success states.
- Clear financial summaries.
- Correct VND currency formatting.

Use a coherent design system.

Suggested pages:

1. Login/Register
2. Personal Dashboard
3. Personal Expense History
4. Create Bill
5. Bill Detail and Item Allocation
6. Groups Overview
7. Group Detail
8. Invitations and Pending Confirmations
9. Settlement Preview
10. Settlement History / Transfer Confirmation

Avoid unnecessary pages if they slow down delivery of the core flows.

For the dashboard, consider showing:

- Monthly personal spending.
- Amount paid on behalf of others.
- Outstanding receivables.
- Outstanding payables.
- Recent expenses.
- Active groups.
- Pending actions.

Clearly distinguish **personal consumption**, **money advanced**, and **outstanding balances**.

Do not display meaningless decorative statistics.

Use real persisted data for all financial values.

---

# 7. Features Explicitly Out of Scope

Do not spend time implementing:

- Receipt OCR.
- AI retrieval.
- RAG.
- LLM chat.
- OpenRouter API integration.
- Banking integrations.
- Payment gateway integrations.
- Real-time collaboration infrastructure.
- Multi-currency conversion.
- Advanced expense forecasting.
- Production deployment infrastructure.

OCR and retrieval may appear as disabled or clearly labeled future features.

Do not request API keys.

The MVP must work locally without any paid external API.

---

# 8. Database and Security Requirements

Use Prisma with SQLite.

Model the necessary entities based on the supplied ERDs, including the essential relationships between:

- Users
- Groups
- Group Memberships
- Bills
- Bill Items
- Allocations
- Invitations / Claims
- Settlements
- Settlement Bills
- Transfers
- Personal Transactions

You may simplify the schema when justified, but do not remove relationships required by the primary user journeys.

Important:

- Hash passwords securely.
- Use secure sessions.
- Validate all server-side inputs.
- Enforce authorization on every sensitive operation.
- Ensure only authorized users can view or modify private data.
- Never trust user IDs supplied by the frontend as proof of identity.
- Enforce financial consistency on the backend.
- Use database transactions for important state changes.
- Prevent duplicate settlement processing.
- Do not expose private financial data to unrelated users.
- Do not commit secrets or real API keys.

All financial calculations must be deterministic and testable.

---

# 9. Implementation Approach

Work in phases, but complete the application without waiting for approval between phases.

### Phase 1 — Inspection and Planning

- Read the diagrams.
- Document business requirements.
- Choose a coherent schema and project structure.
- Identify implementation priorities.

### Phase 2 — Project Foundation

- Initialize Next.js.
- Configure Tailwind and UI components.
- Configure Prisma and SQLite.
- Implement authentication.
- Create database migrations.
- Prepare seed data.

### Phase 3 — Core Application

- Build the dashboard.
- Implement personal expenses.
- Implement bill creation.
- Implement groups and memberships.

### Phase 4 — Collaborative Features

- Implement item allocation.
- Implement confirmation and claims.
- Implement bill locking.
- Implement pending action screens.

### Phase 5 — Settlements

- Implement group balance calculations.
- Implement settlement preview.
- Implement settlement confirmation.
- Implement transfer states and history.

### Phase 6 — Verification and Polish

- Test business logic.
- Test authorization.
- Test the complete A/B/C scenario.
- Improve UI consistency.
- Fix errors.
- Write documentation.

Prioritize end-to-end correctness over implementing optional features.

If scope becomes excessive, simplify secondary features first. Do not replace the core settlement or allocation logic with hardcoded frontend data.

---

# 10. Testing Requirements

Include automated tests for:

1. Personal expense ownership and privacy.
2. Item allocation to multiple users.
3. Exact preservation of bill totals.
4. Direct assignment confirmation.
5. Self-claim approval.
6. Preventing incomplete bills from being locked.
7. Correct group net-balance calculations.
8. The A/B/C settlement example.
9. Preventing duplicate settlements.
10. Preventing unauthorized financial mutations.

Prefer focused unit tests for financial logic and integration tests for critical database operations.

If practical, add a browser-based smoke test covering the core user journey.

Run the available:

- Type checking
- Linting
- Automated tests
- Production build
- Database migrations and seeding

Fix failures before completion.

Do not report a test as passed unless you actually ran it.

---

# 11. Local Development Experience

The project should be straightforward to run on a Windows development machine using VS Code and Node.js.

Provide useful scripts, such as:

```bash
npm install
npm run db:setup
npm run dev
npm run test
npm run build
```

Adapt the commands to the actual configuration.

Provide:

- `.env.example`
- `README.md`
- `docs/DEMO_GUIDE.md`
- `docs/ARCHITECTURE.md`

The README must explain:

- Required software.
- Setup commands.
- Database initialization.
- How to start the app.
- Demo credentials.
- How to restore demo data.
- Important limitations.

`docs/DEMO_GUIDE.md` must contain a concise step-by-step walkthrough of the group scenario for a live university team presentation.

Do not assume the user already knows the project setup.

---

# 12. Completion Criteria

The task is complete only when:

- The application builds successfully.
- The database is initialized.
- The seeded demo accounts are usable.
- The frontend can read and modify persistent data.
- Bills can be created with multiple items.
- Users can interact through group membership.
- Allocations and confirmations work.
- Bills can be locked correctly.
- Multiple bills can accumulate before settlement.
- Group settlement calculates the correct net balances.
- The demo scenario produces C → A: 150,000 VND.
- Transfer states can be confirmed.
- Personal spending is not double-counted.
- Core authorization and financial tests pass.
- The README describes how to run the application.

At the end, report:

1. What was implemented.
2. What was intentionally deferred.
3. Which validation commands ran and their results.
4. Any known limitations.
5. Exact commands to launch the application.
6. The recommended live demo sequence.

**Do not stop after generating a plan or scaffolding. Continue implementing and validating the functional MVP.**

You are authorized to create and modify project files, install necessary dependencies, run migrations, create local development databases, execute tests, and launch local development commands within this repository.

Do not delete unrelated existing files. Do not use real external credentials. Do not deploy the application or perform external financial operations.

Build the best coherent, demonstrable version of this product that can run locally.

**Start by inspecting the ZIP archive and its diagrams, then proceed to implementation.**