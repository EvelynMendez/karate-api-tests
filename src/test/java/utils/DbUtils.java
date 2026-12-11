package utils;

import java.sql.Connection;
import java.sql.DatabaseMetaData;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Utilidades estáticas para conectarse a PostgreSQL desde las pruebas Karate.
 *
 * <p>La conexión se configura con system properties (con valores por defecto
 * para la base local en Docker):</p>
 * <ul>
 *   <li>{@code db.url} → {@code jdbc:postgresql://localhost:5432/karate_db}</li>
 *   <li>{@code db.user} → {@code karate}</li>
 *   <li>{@code db.password} → {@code karate}</li>
 * </ul>
 *
 * <pre>
 * * def Db = Java.type('utils.DbUtils')
 * * assert Db.isConnected()
 * * def rows = Db.query('select * from users order by id')
 * * def user = Db.queryOne('select * from users where username = ?', ['Bret'])
 * * match user.name == '#string'
 * </pre>
 *
 * <p>Cada método abre y cierra su propia conexión (try-with-resources), así que
 * es seguro usarlo desde escenarios que corren en paralelo.</p>
 */
public final class DbUtils {

    private static final String DEFAULT_URL = "jdbc:postgresql://localhost:5432/karate_db";
    private static final String DEFAULT_USER = "karate";
    private static final String DEFAULT_PASSWORD = "karate";
    private static final int VALID_TIMEOUT_SECONDS = 5;

    private DbUtils() {
    }

    // ---------- Configuración ----------

    private static String url() {
        return System.getProperty("db.url", DEFAULT_URL);
    }

    private static String user() {
        return System.getProperty("db.user", DEFAULT_USER);
    }

    private static String password() {
        return System.getProperty("db.password", DEFAULT_PASSWORD);
    }

    // ---------- Conexión ----------

    /**
     * Abre una conexión nueva. Quien la llame es responsable de cerrarla.
     *
     * @throws RuntimeException si no es posible conectarse
     */
    public static Connection getConnection() {
        try {
            return openConnection();
        } catch (SQLException e) {
            throw new RuntimeException("No se pudo conectar a la base de datos " + url()
                    + " con el usuario '" + user() + "': " + e.getMessage(), e);
        }
    }

    /** {@code true} si se puede abrir una conexión válida; nunca lanza excepción por errores SQL. */
    public static boolean isConnected() {
        try (Connection conn = openConnection()) {
            return conn.isValid(VALID_TIMEOUT_SECONDS);
        } catch (SQLException e) {
            return false;
        }
    }

    /**
     * Información de la base de datos conectada: {@code product}, {@code version},
     * {@code url}, {@code user} y {@code database}.
     */
    public static Map<String, Object> getDatabaseInfo() {
        try (Connection conn = openConnection()) {
            DatabaseMetaData meta = conn.getMetaData();
            Map<String, Object> info = new LinkedHashMap<>();
            info.put("product", meta.getDatabaseProductName());
            info.put("version", meta.getDatabaseProductVersion());
            info.put("url", meta.getURL());
            info.put("user", meta.getUserName());
            info.put("database", conn.getCatalog());
            return info;
        } catch (SQLException e) {
            throw new RuntimeException("Error al obtener la información de la base de datos "
                    + url() + ": " + e.getMessage(), e);
        }
    }

    // ---------- Consultas ----------

    /** Ejecuta un SELECT sin parámetros y devuelve todas las filas. */
    public static List<Map<String, Object>> query(String sql) {
        return query(sql, null);
    }

    /**
     * Ejecuta un SELECT con parámetros posicionales ({@code ?}) y devuelve todas las filas.
     * Cada fila es un mapa ordenado columna → valor (clave = etiqueta de la columna).
     */
    public static List<Map<String, Object>> query(String sql, List<Object> params) {
        try (Connection conn = openConnection();
             PreparedStatement ps = prepare(conn, sql, params);
             ResultSet rs = ps.executeQuery()) {
            ResultSetMetaData meta = rs.getMetaData();
            int columns = meta.getColumnCount();
            List<Map<String, Object>> rows = new ArrayList<>();
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                for (int i = 1; i <= columns; i++) {
                    row.put(meta.getColumnLabel(i), convert(rs.getObject(i)));
                }
                rows.add(row);
            }
            return rows;
        } catch (SQLException e) {
            throw new RuntimeException("Error al ejecutar la consulta [" + sql + "]: " + e.getMessage(), e);
        }
    }

    /** Primera fila del SELECT, o {@code null} si no hay resultados. */
    public static Map<String, Object> queryOne(String sql) {
        return queryOne(sql, null);
    }

    /** Primera fila del SELECT con parámetros, o {@code null} si no hay resultados. */
    public static Map<String, Object> queryOne(String sql, List<Object> params) {
        List<Map<String, Object>> rows = query(sql, params);
        return rows.isEmpty() ? null : rows.get(0);
    }

    // ---------- Modificaciones ----------

    /** Ejecuta un INSERT/UPDATE/DELETE/DDL sin parámetros y devuelve las filas afectadas. */
    public static int update(String sql) {
        return update(sql, null);
    }

    /** Ejecuta un INSERT/UPDATE/DELETE con parámetros posicionales y devuelve las filas afectadas. */
    public static int update(String sql, List<Object> params) {
        try (Connection conn = openConnection();
             PreparedStatement ps = prepare(conn, sql, params)) {
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new RuntimeException("Error al ejecutar la sentencia [" + sql + "]: " + e.getMessage(), e);
        }
    }

    // ---------- Internos ----------

    /** Abre la conexión dejando propagar la SQLException para que cada método la envuelva con su contexto. */
    private static Connection openConnection() throws SQLException {
        return DriverManager.getConnection(url(), user(), password());
    }

    private static PreparedStatement prepare(Connection conn, String sql, List<Object> params) throws SQLException {
        PreparedStatement ps = conn.prepareStatement(sql);
        try {
            if (params != null) {
                for (int i = 0; i < params.size(); i++) {
                    ps.setObject(i + 1, params.get(i));
                }
            }
            return ps;
        } catch (SQLException | RuntimeException e) {
            ps.close();
            throw e;
        }
    }

    /** Convierte tipos JDBC de fecha/hora a String para que Karate los compare fácilmente. */
    private static Object convert(Object value) {
        if (value instanceof java.sql.Timestamp
                || value instanceof java.sql.Date
                || value instanceof java.sql.Time) {
            return value.toString();
        }
        return value;
    }
}
