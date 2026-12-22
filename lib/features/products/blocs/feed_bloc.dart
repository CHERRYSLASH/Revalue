import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/feed_post_model.dart';
import '../data/product_model.dart';
import 'feed_event.dart';
import 'feed_state.dart';

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  List<FeedPost> _currentPosts = [];

  FeedBloc() : super(FeedInitial()) {
    
    on<LoadFeedPosts>((event, emit) async {
      print("🚀 FEED BLOC: Fetching posts..."); // ADD THIS LINE
      emit(FeedLoading());
      
      try {
        await Future.delayed(const Duration(seconds: 1)); 
        _currentPosts = _getMockFeed();
        
        print("✅ FEED BLOC: Found ${_currentPosts.length} posts!"); // ADD THIS LINE
        emit(FeedLoaded(posts: List.from(_currentPosts)));
      } catch (e) {
        emit(FeedError(message: "Failed to load feed."));
      }
    });

    on<ToggleLikePost>((event, emit) {
      if (state is FeedLoaded) {
        final postIndex = _currentPosts.indexWhere((post) => post.id == event.postId);
        
        if (postIndex != -1) {
          final post = _currentPosts[postIndex];
          
          post.isLikedByMe = !post.isLikedByMe;
          post.likes += post.isLikedByMe ? 1 : -1;

          // Emit a brand new state with the updated list so the UI repaints the heart icon
          emit(FeedLoaded(posts: List.from(_currentPosts)));
        }
      }
    });
  }

  // Sample posts. The tagged items are copies of real products, so they match in the cart.
  List<FeedPost> _getMockFeed() {
    return [
      FeedPost(
        id: 'post_1',
        authorName: 'Jane Irish',
        authorHandle: '@janeirish',
        authorInitials: 'JI',
        postImageUrl: _denimJacket.imageUrl,
        likes: 892,
        taggedProducts: [_denimJacket, _graphicTee],
      ),
      FeedPost(
        id: 'post_2',
        authorName: 'Chris Madison',
        authorHandle: '@madchris',
        authorInitials: 'CM',
        postImageUrl: _joggers.imageUrl,
        likes: 1240,
        taggedProducts: [_joggers],
      ),
    ];
  }
}

final _denimJacket = Product(
  id: '1',
  name: 'Oversized Denim Jacket',
  description: 'Vintage wash, 100% cotton, durable fit.',
  price: 89.99,
  stock: 20,
  imageUrl: 'https://images.unsplash.com/photo-1577660002965-04865592fc60?q=80&w=600&auto=format&fit=crop',
  size: 'L',
  condition: 'Good',
  originalPrice: 140,
  sellerName: 'Maya',
);

final _joggers = Product(
  id: '2',
  name: 'Tech-Fleece Joggers',
  description: 'Breathable fabric with moisture-wicking technology.',
  price: 55,
  stock: 35,
  imageUrl: 'https://images.unsplash.com/photo-1762575910569-46971cd69df3?q=80&w=600&auto=format&fit=crop',
  size: 'M',
  condition: 'Like new',
  originalPrice: 90,
  sellerName: 'Arjun',
);

final _graphicTee = Product(
  id: '4',
  name: 'Graphic Heavyweight Tee',
  description: 'Premium heavyweight cotton with screen-printed design.',
  price: 35,
  stock: 50,
  imageUrl: 'https://images.unsplash.com/photo-1627225793904-a2f900a6e4cf?q=80&w=600&auto=format&fit=crop',
  size: 'XL',
  condition: 'New with tags',
  originalPrice: 50,
  sellerName: 'Maya',
);
