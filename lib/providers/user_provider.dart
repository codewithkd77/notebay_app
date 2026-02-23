import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

/// Provider: user profile
final userProfileProvider =
    FutureProvider.autoDispose<UserModel>((ref) async {
  final response = await ApiService().dio.get('/user/profile');
  return UserModel.fromJson(response.data);
});

/// Update user name
Future<UserModel> updateUserName(String newName) async {
  final response = await ApiService().dio.put(
    '/user/profile/name',
    data: {'name': newName},
  );
  return UserModel.fromJson(response.data);
}

/// Upload profile picture
Future<UserModel> uploadProfilePicture(String imagePath) async {
  final formData = FormData.fromMap({
    'image': await MultipartFile.fromFile(imagePath),
  });

  final response = await ApiService().dio.post(
    '/user/profile/picture',
    data: formData,
    options: Options(contentType: 'multipart/form-data'),
  );

  return UserModel.fromJson(response.data);
}
