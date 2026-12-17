import '../entities/home_feed.dart';

abstract class HomeRepository {
  Future<HomeFeedData> fetchHomeFeed();
}
