/// Provisional product policy. Populate only with approved product requirements.
/// No transaction limits or legal entitlements are inferred by the UI.
class TierPolicy {
  const TierPolicy({
    required this.number,
    required this.name,
    required this.description,
    required this.requirements,
    required this.access,
    this.approvedLimitDescription,
  });
  final int number;
  final String name;
  final String description;
  final List<String> requirements;
  final String access;
  final String? approvedLimitDescription;
}

const defaultTierPolicies = [
  TierPolicy(
    number: 1,
    name: 'Basic account',
    description: 'Start with the essentials.',
    requirements: ['Customer registration', 'Phone number verification'],
    access: 'Basic wallet access after registration and phone verification.',
  ),
  TierPolicy(
    number: 2,
    name: 'BVN verification',
    description: 'Verify your identity with your BVN.',
    requirements: [
      'Tier 1 completed',
      '11-digit BVN',
      'Legal name and date of birth',
      'Consent to identity verification',
    ],
    access: 'Access to additional wallet services, once enabled by Credify.',
  ),
  TierPolicy(
    number: 3,
    name: 'Enhanced verification',
    description: 'Complete your identity checks.',
    requirements: [
      'Tier 2 completed',
      '11-digit NIN',
      'Facial verification',
      'Liveness check',
    ],
    access:
        'Access to the full set of eligible wallet services, subject to review.',
  ),
];

enum IdentityKind { bvn, nin }

extension IdentityKindLabel on IdentityKind {
  String get label => this == IdentityKind.bvn ? 'BVN' : 'NIN';
  String get fullName => this == IdentityKind.bvn
      ? 'Bank Verification Number'
      : 'National Identification Number';
  int get tier => this == IdentityKind.bvn ? 2 : 3;
}

enum VerificationStage {
  processing,
  success,
  failed,
  pending,
  rejected,
  unavailable,
}

class VerificationView {
  const VerificationView(this.kind, this.stage, {this.preview = false});
  final IdentityKind kind;
  final VerificationStage stage;
  final bool preview;
}

class IdentityFormOptions {
  const IdentityFormOptions(this.kind, {this.preview = false});
  final IdentityKind kind;
  final bool preview;
}

/// This implementation deliberately cannot accept or transmit sensitive data.
/// Replace it with an authorized SDK adapter when integration is approved.
abstract interface class VerificationGateway {
  bool get isAvailable;
}

class UnconnectedVerificationGateway implements VerificationGateway {
  const UnconnectedVerificationGateway();
  @override
  bool get isAvailable => false;
}

String? validateIdentifier(String? value, IdentityKind kind) {
  if (value == null || !RegExp(r'^\d{11}$').hasMatch(value)) {
    return 'Enter your 11-digit ${kind.label}.';
  }
  if (RegExp(r'^(\d)\1{10}$').hasMatch(value)) {
    return 'Check your ${kind.label}. Repeated digits are not valid.';
  }
  return null;
}

String? validateLegalName(String? value) =>
    value == null || value.trim().length < 2
    ? 'Enter your name as it appears on your identity record.'
    : null;
String? validateBirthDate(String? value) {
  final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(value ?? '');
  if (match == null) {
    return 'Use DD/MM/YYYY.';
  }
  final day = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final year = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  if (date.day != day ||
      date.month != month ||
      date.year != year ||
      date.isAfter(DateTime.now()) ||
      year < 1900) {
    return 'Enter a valid date of birth.';
  }
  return null;
}
