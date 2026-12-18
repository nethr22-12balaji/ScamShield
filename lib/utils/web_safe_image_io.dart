import 'dart:io';
import 'package:flutter/widgets.dart';

Widget buildWebSafeImage(String path, BoxFit fit) {
  return Image.file(File(path), fit: fit);
}
