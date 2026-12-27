import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Full-screen, zoomable view of a customer document's images. With several
/// images: swipe, use the arrows, or tap a thumbnail in the strip below.
class DocumentImageViewerScreen extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String? title;
  const DocumentImageViewerScreen({super.key, required this.images, this.initialIndex = 0, this.title});

  @override
  State<DocumentImageViewerScreen> createState() => _DocumentImageViewerScreenState();
}

class _DocumentImageViewerScreenState extends State<DocumentImageViewerScreen> {
  late int _index = widget.initialIndex.clamp(0, widget.images.length - 1);
  late final PageController _pageController = PageController(initialPage: _index);

  bool get _multiple => widget.images.length > 1;

  void _goTo(int index) {
    if (index < 0 || index >= widget.images.length) return;
    _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(children: [
        // Its own row, not an overlay, so a light document photo can never hide the close button.
        SafeArea(bottom: false, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
          child: Row(children: [
            IconButton(
              key: const ValueKey('close-image-viewer'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
            Expanded(child: Text(
              widget.title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge, color: Colors.white),
            )),
            SizedBox(
              width: 48,
              child: widget.images.length > 1
                  ? Text('${_index + 1} / ${widget.images.length}', textAlign: TextAlign.center, style: robotoRegular.copyWith(color: Colors.white))
                  : null,
            ),
          ]),
        )),

        Expanded(child: Stack(children: [
          PhotoViewGallery.builder(
            pageController: _pageController,
            itemCount: widget.images.length,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            onPageChanged: (index) => setState(() => _index = index),
            builder: (context, index) => PhotoViewGalleryPageOptions(
              imageProvider: CachedNetworkImageProvider(widget.images[index]),
              initialScale: PhotoViewComputedScale.contained,
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 4,
              heroAttributes: PhotoViewHeroAttributes(tag: widget.images[index]),
              errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48)),
            ),
            loadingBuilder: (context, event) => const Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
          ),

          if (_multiple && _index > 0)
            Positioned(left: Dimensions.paddingSizeSmall, top: 0, bottom: 0, child: Center(child: _ArrowButton(
              key: const ValueKey('viewer-previous'), icon: Icons.chevron_left_rounded, onTap: () => _goTo(_index - 1),
            ))),
          if (_multiple && _index < widget.images.length - 1)
            Positioned(right: Dimensions.paddingSizeSmall, top: 0, bottom: 0, child: Center(child: _ArrowButton(
              key: const ValueKey('viewer-next'), icon: Icons.chevron_right_rounded, onTap: () => _goTo(_index + 1),
            ))),
        ])),

        if (_multiple)
          SafeArea(top: false, child: SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
              itemCount: widget.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: Dimensions.paddingSizeSmall),
              itemBuilder: (context, index) => InkWell(
                key: ValueKey('viewer-thumbnail-$index'),
                onTap: () => _goTo(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall + 1),
                    border: Border.all(color: index == _index ? Theme.of(context).primaryColor : Colors.white24, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall - 1),
                    child: Opacity(
                      opacity: index == _index ? 1 : 0.6,
                      child: CustomImageWidget(image: widget.images[index], width: 52, height: 52, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
          )),
      ]),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ArrowButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall), child: Icon(icon, color: Colors.white, size: 30)),
      ),
    );
  }
}
