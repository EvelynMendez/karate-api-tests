package examples.login;

import io.karatelabs.core.Runner;
import io.karatelabs.core.SuiteResult;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Ejecuta solo los features de login: mvn test -Dtest=LoginRunner
 * (login-mock.feature y login-attempt.feature llevan @ignore y se excluyen).
 *
 * Usa Runner + assertEquals (igual que ExamplesTest) para que un escenario
 * fallido haga fallar el build; con @Karate.Test Surefire no detecta los fallos.
 */
class LoginRunner {

    @Test
    void testLogin() {
        SuiteResult result = Runner.path("classpath:examples/login")
                .tags("~@ignore")
                .outputCucumberJson(true)
                .outputJunitXml(true)
                .parallel(1);
        assertEquals(0, result.getScenarioFailedCount(), "Hay escenarios de login fallidos");
    }
}
