Uri? challengeLink(Uri base, String code) {
  if (!['http', 'https'].contains(base.scheme) ||
      base.host.isEmpty ||
      !RegExp(r'^[a-f0-9]{10}$').hasMatch(code)) {
    return null;
  }
  return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: base.path,
      fragment: '/challenge/$code');
}

String initialAppLocation(Uri base, {bool pixelTrial = false}) {
  final fragment = base.fragment;
  if (RegExp(r'^/challenge/[a-f0-9]{10}$').hasMatch(fragment)) return fragment;
  return pixelTrial ? '/pixel-lab' : '/where';
}
