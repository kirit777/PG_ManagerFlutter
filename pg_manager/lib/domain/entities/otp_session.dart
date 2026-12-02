import 'package:equatable/equatable.dart';

class OtpSession extends Equatable {
  const OtpSession({
    required this.phone,
    required this.verificationId,
    required this.isRegistration,
    this.resendToken,
    this.fullName,
    this.businessName,
    this.email,
    this.devOtpHint,
  });

  final String phone;
  final String verificationId;
  final bool isRegistration;
  final int? resendToken;
  final String? fullName;
  final String? businessName;
  final String? email;
  final String? devOtpHint;

  OtpSession copyWith({
    String? phone,
    String? verificationId,
    bool? isRegistration,
    int? resendToken,
    String? fullName,
    String? businessName,
    String? email,
    String? devOtpHint,
  }) {
    return OtpSession(
      phone: phone ?? this.phone,
      verificationId: verificationId ?? this.verificationId,
      isRegistration: isRegistration ?? this.isRegistration,
      resendToken: resendToken ?? this.resendToken,
      fullName: fullName ?? this.fullName,
      businessName: businessName ?? this.businessName,
      email: email ?? this.email,
      devOtpHint: devOtpHint ?? this.devOtpHint,
    );
  }

  @override
  List<Object?> get props => [
        phone,
        verificationId,
        isRegistration,
        resendToken,
        fullName,
        businessName,
        email,
        devOtpHint,
      ];
}
