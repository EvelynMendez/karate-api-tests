package utils;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Properties;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Utilidades estáticas para las pruebas Karate.
 *
 * <pre>
 * * def Utils = Java.type('utils.TestUtils')
 * * def email = Utils.randomEmail()
 * </pre>
 */
public final class TestUtils {

    private static final String ALPHANUM = "abcdefghijklmnopqrstuvwxyz0123456789";

    private TestUtils() {
    }

    // ---------- Valores aleatorios / únicos ----------

    public static String uuid() {
        return UUID.randomUUID().toString();
    }

    public static String randomString(int length) {
        if (length < 0) {
            throw new IllegalArgumentException("length debe ser >= 0");
        }
        StringBuilder sb = new StringBuilder(length);
        ThreadLocalRandom rnd = ThreadLocalRandom.current();
        for (int i = 0; i < length; i++) {
            sb.append(ALPHANUM.charAt(rnd.nextInt(ALPHANUM.length())));
        }
        return sb.toString();
    }

    public static int randomInt(int min, int max) {
        if (min > max) {
            throw new IllegalArgumentException("min no puede ser mayor que max");
        }
        return ThreadLocalRandom.current().nextInt(min, max + 1);
    }

    public static String randomEmail() {
        return randomEmail("example.com");
    }

    public static String randomEmail(String domain) {
        return "user." + randomString(10) + "@" + domain;
    }

    /** Milisegundos desde epoch. */
    public static long timestamp() {
        return System.currentTimeMillis();
    }

    /** Fecha y hora actual en formato ISO-8601 (UTC). */
    public static String isoTimestamp() {
        return Instant.now().toString();
    }

    /** Fecha actual con el patrón indicado, p. ej. "yyyy-MM-dd". */
    public static String today(String pattern) {
        return LocalDate.now().format(DateTimeFormatter.ofPattern(pattern));
    }

    // ---------- Lectura de archivos y propiedades ----------

    /** Lee un recurso del classpath como texto UTF-8 (p. ej. "examples/posts/create-post.json"). */
    public static String readResource(String path) {
        String normalized = path.startsWith("/") ? path.substring(1) : path;
        try (InputStream in = TestUtils.class.getClassLoader().getResourceAsStream(normalized)) {
            if (in == null) {
                throw new IllegalArgumentException("Recurso no encontrado: " + path);
            }
            return new String(in.readAllBytes(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo leer el recurso: " + path, e);
        }
    }

    /** Carga un archivo .properties del classpath como mapa. */
    public static Map<String, Object> loadProperties(String path) {
        String normalized = path.startsWith("/") ? path.substring(1) : path;
        Properties props = new Properties();
        try (InputStream in = TestUtils.class.getClassLoader().getResourceAsStream(normalized)) {
            if (in == null) {
                throw new IllegalArgumentException("Propiedades no encontradas: " + path);
            }
            props.load(in);
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo leer las propiedades: " + path, e);
        }
        Map<String, Object> result = new LinkedHashMap<>();
        props.stringPropertyNames().stream().sorted().forEach(k -> result.put(k, props.getProperty(k)));
        return result;
    }

    // ---------- Headers y tokens ----------

    public static String basicAuth(String user, String password) {
        String raw = user + ":" + password;
        return "Basic " + Base64.getEncoder().encodeToString(raw.getBytes(StandardCharsets.UTF_8));
    }

    public static String bearer(String token) {
        return "Bearer " + token;
    }

    /** Headers JSON comunes; si token no es nulo ni vacío agrega Authorization: Bearer. */
    public static Map<String, Object> headers(String token) {
        Map<String, Object> h = new LinkedHashMap<>();
        h.put("Content-Type", "application/json");
        h.put("Accept", "application/json");
        if (token != null && !token.isEmpty()) {
            h.put("Authorization", bearer(token));
        }
        return h;
    }

    // ---------- Comparaciones ----------

    /** Verifica que {@code actual} contenga todas las claves/valores de {@code expected}. */
    public static boolean containsAll(Map<String, Object> actual, Map<String, Object> expected) {
        if (actual == null || expected == null) {
            return false;
        }
        return expected.entrySet().stream()
                .allMatch(e -> actual.containsKey(e.getKey())
                        && java.util.Objects.equals(actual.get(e.getKey()), e.getValue()));
    }

    /** Compara dos números con tolerancia. */
    public static boolean approxEquals(double a, double b, double delta) {
        return Math.abs(a - b) <= delta;
    }

    // ---------- Esquemas reutilizables (para 'match' de Karate) ----------

    public static Map<String, Object> postSchema() {
        Map<String, Object> s = new LinkedHashMap<>();
        s.put("id", "#number");
        s.put("userId", "#number");
        s.put("title", "#string");
        s.put("body", "#string");
        return s;
    }

    public static Map<String, Object> userSchema() {
        Map<String, Object> s = new LinkedHashMap<>();
        s.put("id", "#number");
        s.put("name", "#string");
        s.put("username", "#string");
        s.put("email", "#string");
        return s;
    }
}
