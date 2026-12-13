import 'package:flutter_test/flutter_test.dart';
import 'package:wartegsansanbahari/models/login.dart';

void main() {
  test('serializes the exact login email and password', () {
    final user = UserModel(email: 'user@example.com', password: 'secret123');

    expect(user.toJson(), {
      'email': 'user@example.com',
      'password': 'secret123',
    });
  });

  test('deserializes a login response', () {
    final user = UserModel.fromJson({
      'email': 'user@example.com',
      'password': 'secret123',
    });

    expect(user.email, 'user@example.com');
    expect(user.password, 'secret123');
  });

  test('reads token and username from nested API response', () {
    final user = UserModel.fromJson({
      'success': true,
      'data': {
        'access_token': 'access-token',
        'user': {'id': 7, 'username': 'pemilik'},
      },
    });

    expect(user.token, 'access-token');
    expect(user.name, 'pemilik');
    expect(user.id, '7');
  });
}
