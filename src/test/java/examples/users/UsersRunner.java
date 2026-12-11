package examples.users;

import io.karatelabs.core.Runner;
import io.karatelabs.core.SuiteResult;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Ejecuta solo los features de users: mvn test -Dtest=UsersRunner
 *
 * Usa Runner + assertEquals (igual que ExamplesTest) para que un escenario
 * fallido haga fallar el build; con @Karate.Test Surefire no detecta los fallos.
 */
class UsersRunner {

    @Test
    void testUsers() {
        SuiteResult result = Runner.path("classpath:examples/users")
                .tags("~@ignore")
                .outputCucumberJson(true)
                .outputJunitXml(true)
                .parallel(1);
        assertEquals(0, result.getScenarioFailedCount(), "Hay escenarios de users fallidos");
    }
}
