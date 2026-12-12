abstract final class FliqHandle {
  static final _shape = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  static String? read(String typed) {
    var bare = typed.trim().toLowerCase();
    if (bare.startsWith('@')) bare = bare.substring(1);
    final dot = bare.indexOf('.');
    if (dot > 0) bare = bare.substring(0, dot);
    return bare.length >= 2 && bare.length <= 32 && _shape.hasMatch(bare) ? bare : null;
  }

  static String display(String handle) => '@$handle';
}
