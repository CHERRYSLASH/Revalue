import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../cart/presentation/cart_screen.dart';
import '../blocs/feed_bloc.dart';
import '../blocs/feed_event.dart';
import '../blocs/feed_state.dart';
import '../data/feed_post_model.dart';
import 'item_card.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: BlocBuilder<FeedBloc, FeedState>(
        builder: (context, state) {
          if (state is FeedLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is FeedError) {
            return Center(child: Text(state.message, style: AppText.body.copyWith(color: AppColors.error)));
          }

          if (state is FeedLoaded) {
            return ListView.separated(
              padding: EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
              ),
              itemCount: state.posts.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xxxl),
              itemBuilder: (context, index) => _buildPost(context, state.posts[index]),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildPost(BuildContext context, FeedPost post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xl, right: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.authorName, style: AppText.heading.copyWith(fontSize: 20, fontWeight: FontWeight.w400)),
                    Text(post.authorHandle, style: AppText.caption.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const CartButton(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: AspectRatio(
            aspectRatio: 6 / 7,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                Positioned(left: -10, top: -8, right: -10, bottom: -12, child: PhotoGlow(post.postImageUrl)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  child: ItemPhoto(post.postImageUrl),
                ),
              ],
            ),
          ),
        ),
        Padding(
          // The buttons bring their own padding, so this lines the icons up with the photo.
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          child: Row(
            children: [
              IconButton(
                icon: Icon(post.isLikedByMe ? Icons.favorite : Icons.favorite_border),
                tooltip: post.isLikedByMe ? 'Unlike' : 'Like',
                onPressed: () => context.read<FeedBloc>().add(ToggleLikePost(post.id)),
              ),
              Text('${post.likes}', style: AppText.label.copyWith(fontSize: 15, fontWeight: FontWeight.w400)),
              const SizedBox(width: AppSpacing.sm),
              IconButton(icon: const Icon(Icons.chat_bubble_outline), tooltip: 'Comment', onPressed: () {}),
              IconButton(icon: const Icon(Icons.send_outlined), tooltip: 'Share', onPressed: () {}),
              const Spacer(),
              IconButton(icon: const Icon(Icons.bookmark_border), tooltip: 'Save', onPressed: () {}),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 6),
          child: Text('In this look', style: AppText.heading),
        ),
        // The surrounding Scaffold is behind the photo glow, so the ripple needs its own Material.
        Material(
          type: MaterialType.transparency,
          child: Column(children: [for (final product in post.taggedProducts) ItemRow(product)]),
        ),
      ],
    );
  }
}
