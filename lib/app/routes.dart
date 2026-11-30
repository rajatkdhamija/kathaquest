/// Route paths, in one place so screens never build paths by hand.
abstract final class Routes {
  static const String welcome = '/welcome';
  static const String addChild = '/welcome?add=1';
  static const String quests = '/quests';
  static const String cards = '/cards';
  static const String parent = '/parent';
  static const String reward = '/reward';

  static String realm(String id) => '/realm/$id';

  static String chapter(String id) => '/chapter/$id';

  /// The paywall, opened from [realmId]'s chapters when given.
  static String paywall({String? realmId}) => realmId == null ? '/paywall' : '/paywall?realm=$realmId';
}
