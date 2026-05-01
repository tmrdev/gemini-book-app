import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:postgres/postgres.dart';

Future<Response> onRequest(RequestContext context) async {
  // Only allow POST requests for authentication
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405, body: 'Method Not Allowed');
  }

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final idToken = body['idToken'];
    final email = body['email'];
    final name = body['name'];

    // Note: In a production app, you MUST verify the idToken against Google's
    // public keys using a JWT verification library before trusting the email.

    if (idToken == null || email == null) {
      return Response(statusCode: 400, body: 'Missing idToken or email');
    }

    final pool = context.read<Pool>();

    // Upsert the user into the PostgreSQL database.
    // If the user exists, we return their data; if not, we create them.
    final result = await pool.execute(
      Sql.named('''
        INSERT INTO users (email, display_name) 
        VALUES (@email, @name) 
        ON CONFLICT (email) 
        DO UPDATE SET display_name = @name 
        RETURNING id, email, display_name
      '''),
      parameters: {'email': email, 'name': name ?? 'User'},
    );

    if (result.isEmpty) {
      return Response(
        statusCode: 500,
        body: 'Failed to create or retrieve user',
      );
    }

    final userRow = result.first.toColumnMap();

    // Generate your own backend session token/JWT here to return to the client.
    final sessionToken = 'dummy-jwt-session-token-${userRow['id']}';

    return Response.json(
      body: {
        'message': 'Authentication successful',
        'token': sessionToken,
        'user': userRow,
      },
    );
  } catch (e) {
    return Response(statusCode: 500, body: 'Internal Server Error: $e');
  }
}
