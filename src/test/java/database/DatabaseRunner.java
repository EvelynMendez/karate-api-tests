package database;

import io.karatelabs.core.Runner;
import io.karatelabs.core.SuiteResult;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Ejecuta las pruebas de conexión a la BD PostgreSQL local.
 * Requiere el contenedor "karate-postgres" levantado (docker compose up -d).
 * No forma parte de ExamplesTest: mvn test -Dtest=DatabaseRunner
 *
 * Usa Runner + assertEquals (igual que ExamplesTest) para que un escenario
 * fallido haga fallar el build; con @Karate.Test Surefire no detecta los fallos.
 */
class DatabaseRunner {

    @Test
    void testDatabase() {
        SuiteResult result = Runner.path("classpath:database")
                .tags("~@ignore")
                .outputCucumberJson(true)
                .outputJunitXml(true)
                .parallel(1);
        assertEquals(0, result.getScenarioFailedCount(), "Hay escenarios de BD fallidos");
    }
}
