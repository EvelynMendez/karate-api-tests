package database;

import io.karatelabs.junit6.Karate;

/**
 * Ejecuta las pruebas de conexión a la BD PostgreSQL local.
 * Requiere el contenedor "karate-postgres" levantado (docker compose up -d).
 * No forma parte de ExamplesTest: mvn test -Dtest=DatabaseRunner
 */
class DatabaseRunner {

    @Karate.Test
    Karate testDatabase() {
        return Karate.run("db-connection").relativeTo(getClass());
    }
}
