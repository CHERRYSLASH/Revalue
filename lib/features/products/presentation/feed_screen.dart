import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/presentation/cart_screen.dart';
import '../blocs/feed_bloc.dart';

import '../blocs/feed_state.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  @override
  void initState() {
    super.initState();
   
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.notifications_none_outlined, size: AppSizes.iconLg),
          onPressed: () {},
        ),
        title: const Text('Feed'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, size: AppSizes.iconLg),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CartScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
    
      body: BlocBuilder<FeedBloc, FeedState>(
        builder: (context, state) {
          if (state is FeedLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (state is FeedError) {
            return Center(child: Text(state.message, style: AppText.body.copyWith(color: AppColors.error)));
          }

     
          if (state is FeedLoaded) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  ...state.posts.map((post) => _buildFeedPost(context, post)),
                  const SizedBox(height: AppSpacing.navBarClearance),
                ],
              ),
            );
          }

          return const Center(child: Text("Waiting for data...", style: AppText.bodySecondary));
        },
      ),
    );
  }

  Widget _buildFeedPost(BuildContext context, dynamic post) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm), // Added vertical margin for spacing
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.faint,
                child: Text('CM', style: AppText.caption.copyWith(color: AppColors.textPrimary)),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chris Madison', // Replace with post.authorName
                    style: AppText.label,
                  ),
                  Text(
                    '@madchris', // Replace with post.authorHandle
                    style: AppText.caption,
                  ),
                ],
              ),
              const Spacer(),
              const Icon(Icons.more_horiz, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          AspectRatio(
            aspectRatio: 0.9, 
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Center(
                    child: Icon(Icons.checkroom_outlined, size: 80, color: AppColors.faint),
                  ),
                ),
                
                // Hotspot Tags
                Positioned(top: 70, left: 30, child: _buildOutfitTag('Fleece Oversized Hoodie')),
                Positioned(top: 130, right: 40, child: _buildOutfitTag('Cotton Chinos')),
                Positioned(bottom: 120, left: 80, child: _buildOutfitTag('Sneakers')),

                Positioned(
                  bottom: AppSpacing.lg,
                  left: AppSpacing.lg,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.scrim,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_mall_outlined, size: AppSizes.iconSm, color: AppColors.textPrimary),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'View items in this look',
                          style: AppText.caption.copyWith(color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.favorite_border, size: AppSizes.iconLg),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline, size: AppSizes.iconLg),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.send_outlined, size: AppSizes.iconLg),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                onPressed: () {},
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.bookmark_border, size: AppSizes.iconLg),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutfitTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.scrim,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.faint, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(color: AppColors.textPrimary, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            text,
            style: AppText.caption.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
