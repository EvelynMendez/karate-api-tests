# karate-api-tests

Proyecto de pruebas de API con **Karate 2.1.4** (última versión estable) sobre **Java 21 LTS** y **JUnit 6**.

**Repositorio:** https://github.com/EvelynMendez/karate-api-tests

## Clonar
```bash
git clone https://github.com/EvelynMendez/karate-api-tests.git
cd karate-api-tests
```

## Requisitos
- JDK 21 (Karate 2.x requiere Java 21 o superior)
- Maven 3.9+

## Estructura
```
run-tests.sh                  # wrapper: ejecuta la suite, muestra resumen y avisa por voz (macOS)
docker-compose.yml            # PostgreSQL local para las pruebas de BD
db/init.sql                   # esquema y datos semilla de la BD local
src/test/java
├── karate-config.js          # configuración global (baseUrl, entornos, timeouts)
├── logback-test.xml          # logging
└── examples
    ├── ExamplesTest.java     # suite completa en paralelo
    ├── users
    │   ├── users.feature
    │   └── UsersRunner.java  # runner individual
    ├── posts
    │   ├── posts.feature
    │   ├── create-post.json
    │   └── PostsRunner.java
    └── login                 # HU-001: login contra un mock con estado (o -Dlogin.baseUrl=...)
        ├── login.feature
        ├── login-mock.feature    # @ignore: mock del servicio de autenticación
        ├── login-attempt.feature # @ignore: intento de login reutilizable
        ├── login-data.json
        └── LoginRunner.java
```

## Ejecución
```bash
mvn test                                   # suite completa en paralelo
mvn test -Dkarate.env=qa                   # con entorno
mvn test -Dtest=UsersRunner                # un solo runner
mvn test -Dkarate.options="--tags @smoke"  # por tags
```

### Script `run-tests.sh`
```bash
./run-tests.sh                # entorno qa, todos los escenarios
./run-tests.sh dev            # otro entorno (dev | qa | prod)
./run-tests.sh qa @smoke      # entorno + tags
```

- Usa `qa` por defecto (a diferencia de `mvn test`, que usa `dev`).
- Ejecuta solo `ExamplesTest` y, en macOS, fija `JAVA_HOME` a un JDK 21.
- Al terminar imprime un resumen (pasados/fallidos y tiempo total), calculado a partir de `target/karate-reports/junit-xml/*.xml`, y lo anuncia por voz con `say` en macOS.

## Base de datos local (PostgreSQL)
Requiere Docker. El `docker-compose.yml` levanta **PostgreSQL 17** y `db/init.sql` crea la tabla `users` con 3 registros de ejemplo.

```bash
docker compose up -d                 # levanta el contenedor karate-postgres
mvn test -Dtest=DatabaseRunner       # ejecuta el feature de BD
docker compose down -v               # lo detiene y borra los datos
```

| Parámetro | Valor |
|-----------|-------|
| Host / puerto | `localhost:5432` |
| Base de datos | `karate_db` |
| Usuario / password | `karate` / `karate` |

- La clase de conexión es `utils.DbUtils`; se puede apuntar a otra BD con `-Ddb.url`, `-Ddb.user` y `-Ddb.password`.
- El feature vive en `src/test/java/database/` y **no** forma parte de `mvn test` (`ExamplesTest`), porque necesita Postgres levantado.
- `init.sql` solo se ejecuta la primera vez; para recrear los datos usa `docker compose down -v` y vuelve a levantar.

### macOS sin Docker Desktop (Colima)
Si solo tienes el cliente `docker` de Homebrew, instala un motor ligero con Colima:

```bash
brew install colima docker-compose
colima start
docker context use colima
```

- Si `docker compose` responde `'compose' is not a docker command`, agrega a `~/.docker/config.json` la clave `"cliPluginsExtraDirs": ["/opt/homebrew/lib/docker/cli-plugins"]` (o usa `docker-compose up -d`).
- Si al descargar la imagen falla con `docker-credential-desktop: executable file not found`, borra la línea `"credsStore": "desktop"` de `~/.docker/config.json` (es un resto de Docker Desktop).
- Colima solo monta carpetas dentro de `$HOME`: clona el repo ahí, o `init.sql` llegará al contenedor como una carpeta vacía.

## Reportes
- HTML: `target/karate-reports/karate-summary.html`
- También se generan Cucumber JSON y JUnit XML en `target/karate-reports/`
- Log completo: `target/karate.log`

## Notas sobre la API
La API de ejemplo es https://jsonplaceholder.typicode.com — cambia `baseUrl` en `karate-config.js` por la tuya.

- Las pruebas usan la API real, así que necesitas conexión a internet.
- jsonplaceholder **simula las escrituras**: los POST, PUT y DELETE responden con éxito pero no guardan nada. No encadenes escenarios que dependan de datos creados antes.
