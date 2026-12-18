import 'package:flutter/widgets.dart';

Widget buildWebSafeImage(String path, BoxFit fit) {
  return Image.network(path, fit: fit);
}
