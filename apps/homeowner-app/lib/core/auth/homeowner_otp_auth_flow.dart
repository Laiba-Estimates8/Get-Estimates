enum HomeownerOtpAuthFlow { signup, signin }

extension HomeownerOtpAuthFlowX on HomeownerOtpAuthFlow {
  String get value => switch (this) {
    HomeownerOtpAuthFlow.signup => 'signup',
    HomeownerOtpAuthFlow.signin => 'signin',
  };

  String get titleLabel => switch (this) {
    HomeownerOtpAuthFlow.signup => 'Sign Up',
    HomeownerOtpAuthFlow.signin => 'Sign In',
  };
}

HomeownerOtpAuthFlow parseHomeownerOtpAuthFlow(String? raw) {
  return switch (raw?.trim().toLowerCase()) {
    'signin' => HomeownerOtpAuthFlow.signin,
    _ => HomeownerOtpAuthFlow.signup,
  };
}
