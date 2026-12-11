@login
Feature: HU-001 — Inicio de sesión en LinkedIn (API de autenticación)

  # Casos del Test Plan automatizados vía API (sección 10, "Automatizar — API (Karate DSL)"):
  #   CP-001 (smoke API), CP-002, CP-003, CP-006, CP-007, CP-008, CP-009 y CP-013 pasos 3 y 4.
  # Por defecto cada escenario levanta su propia instancia del mock (login-mock.feature), así el
  # estado de las cuentas (contador, bloqueo) queda aislado y la suite puede correr en paralelo (R-06).
  # Para apuntar a un entorno real: mvn test -Dtest=LoginRunner -Dlogin.baseUrl=https://qa.ejemplo.com
  # (el entorno debe exponer el mismo contrato, incluidos los endpoints de soporte /qa/...).

  Background:
    * def data = read('login-data.json')
    * def realUrl = karate.properties['login.baseUrl']
    * def mock = realUrl ? null : karate.start('classpath:examples/login/login-mock.feature')
    * def authUrl = realUrl ? realUrl : 'http://localhost:' + mock.port
    * url authUrl
    * def password = data.validPassword
    * def users = data.users
    * def errorSchema = { code: '#string', message: '#string' }
    * def lockedSchema = { code: 'ACCOUNT_LOCKED', message: '#string', verificationRequired: true, verificationType: '#string' }
    * def attempt = function(email, pwd) { return { authUrl: authUrl, email: email, password: pwd } }

  @smoke @regression @CP-001
  Scenario: CP-001 — Login exitoso con credenciales válidas devuelve token y redirige al feed
    Given path 'auth', 'login'
    And request { email: '#(users.activo)', password: '#(password)', rememberMe: false }
    When method post
    Then status 200
    And match response ==
      """
      {
        token: '#string',
        tokenType: 'Bearer',
        redirectUrl: '/feed',
        user: { email: '#(users.activo)', firstName: '#string' }
      }
      """
    And match responseHeaders['Set-Cookie'][0] contains 'Secure'
    And match responseHeaders['Set-Cookie'][0] contains 'HttpOnly'

  @smoke @regression @CP-002
  Scenario: CP-002 — Contraseña incorrecta devuelve 401 genérico e incrementa el contador
    Given path 'auth', 'login'
    And request { email: '#(users.activo)', password: 'Incorrecta#1' }
    When method post
    Then status 401
    And match response == errorSchema
    And match response.code == 'INVALID_CREDENTIALS'
    And match response.message == data.genericErrorMessage
    And match response !contains { token: '#notnull' }

    Given path 'qa', 'accounts', users.activo
    When method get
    Then status 200
    And match response contains { status: 'ACTIVE', failedAttempts: 1 }

  @regression @CP-003
  Scenario: CP-003 — Correo no registrado devuelve el mismo error que una contraseña incorrecta
    Given path 'auth', 'login'
    And request { email: '#(users.activo)', password: 'Incorrecta#1' }
    When method post
    Then status 401
    * def wrongPasswordResponse = response
    * def wrongPasswordTime = responseTime

    Given path 'auth', 'login'
    And request { email: '#(users.noRegistrado)', password: '#(password)' }
    When method post
    Then status 401
    # Mismo código, mismo cuerpo: no se revela si el correo existe (R-03)
    And match response == wrongPasswordResponse
    # Paso 4: sin diferencia de tiempo significativa que permita enumerar usuarios
    * def timeDiff = Math.abs(responseTime - wrongPasswordTime)
    * karate.log('Diferencia de tiempo CP-002 vs CP-003 (ms):', timeDiff)
    * assert timeDiff < 500

  @regression @CP-006
  Scenario: CP-006 — 4 intentos fallidos consecutivos no bloquean la cuenta (límite − 1)
    * def args = karate.map([1, 2, 3, 4], function(n) { return attempt(users.limite, 'Incorrecta#' + n) })
    * def results = call read('login-attempt.feature') args
    * def statuses = karate.map(results, function(r) { return r.status })
    * match statuses == [401, 401, 401, 401]
    * match each results[*].body contains { code: 'INVALID_CREDENTIALS' }

    Given path 'qa', 'accounts', users.limite
    When method get
    Then match response contains { status: 'ACTIVE', failedAttempts: 4 }

    Given path 'auth', 'login'
    And request { email: '#(users.limite)', password: '#(password)' }
    When method post
    Then status 200
    And match response.redirectUrl == '/feed'

  @regression @CP-007
  Scenario: CP-007 — Al 5.º intento fallido la cuenta se bloquea y solicita verificación (límite)
    * def args = karate.map([1, 2, 3, 4, 5], function(n) { return attempt(users.limite, 'Incorrecta#' + n) })
    * def results = call read('login-attempt.feature') args
    * def statuses = karate.map(results, function(r) { return r.status })
    * match statuses == [401, 401, 401, 401, 423]
    * match results[4].body == lockedSchema

    Given path 'qa', 'accounts', users.limite
    When method get
    Then status 200
    And match response contains { status: 'LOCKED', failedAttempts: 5 }

    Given path 'qa', 'security-events'
    And param email = users.limite
    When method get
    Then status 200
    And match response contains deep { type: 'ACCOUNT_LOCKED', email: '#(users.limite)' }

  @regression @CP-008
  Scenario: CP-008 — Cuenta bloqueada rechaza credenciales correctas y se desbloquea con la verificación (límite + 1)
    Given path 'auth', 'login'
    And request { email: '#(users.bloqueado)', password: '#(password)' }
    When method post
    Then status 423
    And match response == lockedSchema
    And match response !contains { token: '#notnull' }

    # Verificación con un token inválido: la cuenta sigue bloqueada
    Given path 'auth', 'verify'
    And request { email: '#(users.bloqueado)', captchaToken: 'token-invalido' }
    When method post
    Then status 400

    # Verificación con el captcha en modo de prueba: se desbloquea y el contador vuelve a 0
    Given path 'auth', 'verify'
    And request { email: '#(users.bloqueado)', captchaToken: '#(data.captchaTestToken)' }
    When method post
    Then status 200
    And match response.status == 'ACTIVE'

    Given path 'qa', 'accounts', users.bloqueado
    When method get
    Then match response contains { status: 'ACTIVE', failedAttempts: 0 }

    Given path 'auth', 'login'
    And request { email: '#(users.bloqueado)', password: '#(password)' }
    When method post
    Then status 200

  @regression @CP-009
  Scenario: CP-009 — Un login exitoso reinicia el contador de intentos fallidos
    * def firstFailures = karate.map([1, 2, 3], function(n) { return attempt(users.limite, 'Incorrecta#' + n) })
    * call read('login-attempt.feature') firstFailures

    Given path 'qa', 'accounts', users.limite
    When method get
    Then match response.failedAttempts == 3

    Given path 'auth', 'login'
    And request { email: '#(users.limite)', password: '#(password)' }
    When method post
    Then status 200

    Given path 'qa', 'accounts', users.limite
    When method get
    Then match response.failedAttempts == 0

    * def moreFailures = karate.map([4, 5, 6, 7], function(n) { return attempt(users.limite, 'Incorrecta#' + n) })
    * def results = call read('login-attempt.feature') moreFailures
    * def statuses = karate.map(results, function(r) { return r.status })
    # Sin bloqueo: el contador quedó en 4, no en 7
    * match statuses == [401, 401, 401, 401]

    Given path 'qa', 'accounts', users.limite
    When method get
    Then match response contains { status: 'ACTIVE', failedAttempts: 4 }

  @regression @security @CP-013
  Scenario Outline: CP-013 — Payload malicioso en el correo se rechaza sin error del servidor: <tipo>
    Given path 'auth', 'login'
    And request { email: '#(payload)', password: '#(password)' }
    When method post
    # Formato inválido (400) o error genérico (401); nunca 500 ni acceso
    Then assert responseStatus == 400 || responseStatus == 401
    And match response == errorSchema
    And match response !contains { token: '#notnull' }
    # El valor no se refleja sin escapar en el mensaje
    And match response.message !contains '<script>'
    And match response.message !contains "OR '1'='1'"

    Examples:
      | tipo | payload                            |
      | SQLi | ' OR '1'='1' --@test.com           |
      | XSS  | <script>alert(1)</script>@test.com |
