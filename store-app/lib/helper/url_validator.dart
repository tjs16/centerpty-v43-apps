class UrlValidator {
  static bool isValidUrl(String url) {
    return RegExp(r'^https?:\/\/[\w-]+(\.[\w-]+)+([\w.,@?^=%&:/~+#-]*[\w@?^=%&/~+#-])?$', caseSensitive: false,).hasMatch(url);
  }
}