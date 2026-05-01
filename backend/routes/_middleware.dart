import 'package:dart_frog/dart_frog.dart';
import 'package:postgres/postgres.dart';

// Create a globally available connection pool for PostgreSQL.
// In a production environment, read these credentials from environment variables.
final pool = Pool.withEndpoints(
  [
    Endpoint(
      host: 'localhost',
      database: 'my_database',
      username: 'postgres',
      password: 'password',
      port: 5432,
    )
  ],
  settings: PoolSettings(
    maxConnectionCount: 10,
    sslMode:
        SslMode.disable, // Use SslMode.require for production/cloud databases
  ),
);

// Middleware injects the PostgreSQL pool into the RequestContext
// so any route can access the database easily.
Handler middleware(Handler handler) {
  return handler.use(provider<Pool>((_) => pool));
}
