import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../products/data/product_model.dart';
import '../data/deal_model.dart';

/// What the user should know about [product] being taken, or null if nothing is going on.
(Color, String)? saleStatus(Product product, Deals deals, {required bool isMine}) {
  if (isMine) {
    final requests = deals.toAnswer(product);
    if (product.isReserved) return (AppColors.success, 'Reserved');
    if (requests > 0) return (AppColors.waiting, requests == 1 ? '1 request' : '$requests requests');
    return null;
  }

  final request = deals.requestFor(product);
  if (request != null && request.isAccepted) {
    return (AppColors.success, product.isSold ? 'You bought this' : 'Reserved for you');
  }
  if (product.isSold) return (AppColors.outline, 'Sold');
  if (product.isReserved) return (AppColors.outline, 'Reserved for someone else');
  if (request != null) return (AppColors.waiting, 'Waiting for ${request.person}');
  return null;
}
