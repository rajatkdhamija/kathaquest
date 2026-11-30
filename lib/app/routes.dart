/// Route paths, in one place so screens never build paths by hand.
abstract final class Routes {
  static const String quests = '/quests';
  static const String cards = '/cards';
  static const String parent = '/parent';

  static String chapter(String id) => '/chapter/$id';
}
