import 'package:cached_network_image/cached_network_image.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:flutter/cupertino.dart';

class CustomImageWidget extends StatelessWidget {
  final String image;
  final double height;
  final double width;
  final BoxFit? fit;
  final String? placeholder;
  final bool isNotification;
  const CustomImageWidget({super.key, required this.image, this.height = 8, this.width = 9, this.fit, this.placeholder, this.isNotification = false});

  @override
  Widget build(BuildContext context) {
    final double pixelRatio = MediaQuery.devicePixelRatioOf(context);
    /// Unbounded (double.infinity) sizes can not be converted to a cache size, so only the finite side is used.
    final bool constrainByWidth = width.isFinite && (!height.isFinite || width >= height);
    /// A full-width box (width unbounded, height fixed — a cover banner) fills the screen width, so the decode is sized by
    /// the screen width. Sizing it by the short height would decode it small and blur it once `BoxFit.cover` stretches it.
    final bool constrainByScreenWidth = !width.isFinite && height.isFinite;
    final bool constrainByHeight = !constrainByWidth && !constrainByScreenWidth && height.isFinite;
    return CachedNetworkImage(
      imageUrl: image, height: height, width: width, fit: fit,
      memCacheWidth: constrainByWidth ? (width * pixelRatio).round()
          : constrainByScreenWidth ? (MediaQuery.sizeOf(context).width * pixelRatio).round() : null,
      memCacheHeight: constrainByHeight ? (height * pixelRatio).round() : null,
      fadeInDuration: const Duration(milliseconds: 150),
      fadeOutDuration: const Duration(milliseconds: 100),
      placeholder: (context, url) => Image.asset(isNotification ? Images.notificationPlaceholder : Images.placeholder, height: height, width: width, fit: fit),
      errorWidget: (context, url, error) => Image.asset(isNotification ? Images.notificationPlaceholder : Images.placeholder, height: height, width: width, fit: fit),
    );
  }
}