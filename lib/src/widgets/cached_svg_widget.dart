import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Exibe um SVG da rede guardando o arquivo em cache, para funcionar offline.
/// (CachedNetworkImage não renderiza SVG, então usamos o mesmo cache manager.)
class CachedSvgWidget extends StatelessWidget {
  const CachedSvgWidget({required this.url, this.width, this.height, super.key});

  final String url;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File>(
      future: DefaultCacheManager().getSingleFile(url),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return SvgPicture.file(snapshot.data!, width: width, height: height);
        }
        if (snapshot.hasError) {
          return Icon(Icons.cloud_off, color: Colors.white54, size: width ?? 40);
        }
        return SizedBox(width: width ?? 40, height: height ?? 40);
      },
    );
  }
}
