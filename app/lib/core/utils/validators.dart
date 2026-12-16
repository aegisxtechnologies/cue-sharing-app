/// Pakistan mobile numbers are typed as 10 digits after +92, like 3XX XXXXXXX.
bool isValidMobile(String digits) =>
    digits.replaceAll(RegExp(r'\D'), '').length >= 10;

/// The sign-in code is 6 digits.
const int kOtpLength = 6;

bool isCompleteOtp(String code) => code.length == kOtpLength;
