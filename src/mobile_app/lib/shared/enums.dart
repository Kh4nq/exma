enum BillScopeType {
  personal('PERSONAL'),
  direct('DIRECT'),
  group('GROUP');

  final String jsonValue;
  const BillScopeType(this.jsonValue);
  String toJson() => jsonValue;
  static BillScopeType fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum BillStatus {
  draft('DRAFT'),
  trashed('TRASHED'),
  confirmed('CONFIRMED'),
  cancelled('CANCELLED');

  final String jsonValue;
  const BillStatus(this.jsonValue);
  String toJson() => jsonValue;
  static BillStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum BillClaimStatus {
  none('NONE'),
  collecting('COLLECTING'),
  closed('CLOSED');

  final String jsonValue;
  const BillClaimStatus(this.jsonValue);
  String toJson() => jsonValue;
  static BillClaimStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum BillPaymentStatus {
  notApplicable('NOT_APPLICABLE'),
  unpaid('UNPAID'),
  inProgress('IN_PROGRESS'),
  paid('PAID');

  final String jsonValue;
  const BillPaymentStatus(this.jsonValue);
  String toJson() => jsonValue;
  static BillPaymentStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum GroupRole {
  owner('OWNER'),
  member('MEMBER');

  final String jsonValue;
  const GroupRole(this.jsonValue);
  String toJson() => jsonValue;
  static GroupRole fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum InvitationStatus {
  pending('PENDING'),
  accepted('ACCEPTED'),
  declined('DECLINED');

  final String jsonValue;
  const InvitationStatus(this.jsonValue);
  String toJson() => jsonValue;
  static InvitationStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum ClaimRequestStatus {
  open('OPEN'),
  closed('CLOSED');

  final String jsonValue;
  const ClaimRequestStatus(this.jsonValue);
  String toJson() => jsonValue;
  static ClaimRequestStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum ClaimSubmissionStatus {
  pending('PENDING'),
  approved('APPROVED'),
  rejected('REJECTED'),
  superseded('SUPERSEDED');

  final String jsonValue;
  const ClaimSubmissionStatus(this.jsonValue);
  String toJson() => jsonValue;
  static ClaimSubmissionStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum ObligationStatus {
  open('OPEN'),
  reserved('RESERVED'),
  settled('SETTLED'),
  voided('VOIDED');

  final String jsonValue;
  const ObligationStatus(this.jsonValue);
  String toJson() => jsonValue;
  static ObligationStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum SourceReservationStatus {
  active('ACTIVE'),
  settled('SETTLED');

  final String jsonValue;
  const SourceReservationStatus(this.jsonValue);
  String toJson() => jsonValue;
  static SourceReservationStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum SettlementScope {
  pair('PAIR'),
  group('GROUP');

  final String jsonValue;
  const SettlementScope(this.jsonValue);
  String toJson() => jsonValue;
  static SettlementScope fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum SettlementBatchStatus {
  issued('ISSUED'),
  completedByNetting('COMPLETED_BY_NETTING'),
  completed('COMPLETED');

  final String jsonValue;
  const SettlementBatchStatus(this.jsonValue);
  String toJson() => jsonValue;
  static SettlementBatchStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum TransferStatus {
  unreported('UNREPORTED'),
  pendingConfirmation('PENDING_CONFIRMATION'),
  disputed('DISPUTED'),
  confirmed('CONFIRMED');

  final String jsonValue;
  const TransferStatus(this.jsonValue);
  String toJson() => jsonValue;
  static TransferStatus fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum ItemCategory {
  foodDrink('FOOD_DRINK'),
  groceries('GROCERIES'),
  transport('TRANSPORT'),
  utilities('UTILITIES'),
  entertainment('ENTERTAINMENT'),
  shopping('SHOPPING'),
  health('HEALTH'),
  travel('TRAVEL'),
  uncategorized('UNCATEGORIZED');

  final String jsonValue;
  const ItemCategory(this.jsonValue);
  String toJson() => jsonValue;
  static ItemCategory fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

enum OtpPurpose {
  register('REGISTER'),
  login('LOGIN');

  final String jsonValue;
  const OtpPurpose(this.jsonValue);
  String toJson() => jsonValue;
  static OtpPurpose fromJson(String value) =>
      values.firstWhere((e) => e.jsonValue == value);
}

typedef BillScope = BillScopeType;
typedef CategoryCode = ItemCategory;
typedef ClaimProposalStatus = ClaimSubmissionStatus;
