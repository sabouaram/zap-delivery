class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? error;
  final String? message;

  ApiResponse({required this.success, this.data, this.error, this.message});

  factory ApiResponse.success(T data, {String? message}) =>
      ApiResponse(success: true, data: data, message: message);

  factory ApiResponse.error(String error) =>
      ApiResponse(success: false, error: error);
}
