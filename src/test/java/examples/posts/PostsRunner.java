package examples.posts;

import io.karatelabs.core.Runner;
import io.karatelabs.core.SuiteResult;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Ejecuta solo los features de posts: mvn test -Dtest=PostsRunner
 *
 * Usa Runner + assertEquals (igual que ExamplesTest) para que un escenario
 * fallido haga fallar el build; con @Karate.Test Surefire no detecta los fallos.
 */
class PostsRunner {

    @Test
    void testPosts() {
        SuiteResult result = Runner.path("classpath:examples/posts")
                .tags("~@ignore")
                .outputCucumberJson(true)
                .outputJunitXml(true)
                .parallel(1);
        assertEquals(0, result.getScenarioFailedCount(), "Hay escenarios de posts fallidos");
    }
}
