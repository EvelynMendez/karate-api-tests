@ignore
Feature: Mock del servicio de autenticación (HU-001 — Login LinkedIn)

  # Mock con estado del endpoint de login descrito en el Test Plan (sección 8, nivel Integración):
  #   POST /auth/login                    -> 200 | 400 | 401 | 423
  #   POST /auth/verify                   -> verificación adicional (captcha en modo de prueba)
  #   GET  /qa/accounts/{email}           -> estado y contador de intentos (soporte QA)
  #   GET  /qa/security-events?email=...  -> eventos de seguridad registrados (soporte QA)
  # El contrato es una suposición razonable mientras no exista el Swagger oficial (criterio de entrada).
  # Lleva @ignore para que ExamplesTest no lo ejecute como prueba.
  #
  # Nota: Karate 2 copia las variables JSON del Background en cada petición, así que el estado
  # (contador, bloqueo, eventos) vive dentro del closure de `store`, que se comparte entre peticiones.

  Background:
    * def data = read('login-data.json')
    * def store =
      """
      (function() {
        var accounts = {};
        var events = [];
        var copy = function(o) { return o ? JSON.parse(JSON.stringify(o)) : null };
        return {
          getAccount: function(email) { return copy(accounts[email]) },
          saveAccount: function(a) { accounts[a.email] = copy(a) },
          addEvent: function(e) { events.push(copy(e)) },
          events: function() { return copy(events) }
        };
      })()
      """
    * def getAccount = store.getAccount
    * def saveAccount = store.saveAccount
    * karate.forEach(data.seedAccounts, function(a) { saveAccount(a) })
    * def normalizeEmail = function(e) { return e == null ? '' : ('' + e).trim().toLowerCase() }
    * def isBlank = function(v) { return v == null || ('' + v).trim() == '' }
    * def isValidEmail = function(e) { return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e) }
    * def genericError = function() { return { code: 'INVALID_CREDENTIALS', message: data.genericErrorMessage } }
    * def lockedError = function() { return { code: 'ACCOUNT_LOCKED', message: data.lockedMessage, verificationRequired: true, verificationType: 'CAPTCHA' } }
    * def registerEvent = function(type, email) { store.addEvent({ type: type, email: email, timestamp: new Date().toISOString() }) }
    * def newToken = function() { return 'tok-' + Date.now() + '-' + Math.floor(Math.random() * 1000000000) }
    * def sessionCookie =
      """
      function(token, rememberMe) {
        var c = 'li_at=' + token + '; Path=/; Secure; HttpOnly; SameSite=Lax';
        return rememberMe ? c + '; Max-Age=31536000' : c;
      }
      """

  # ---------- Login ----------
  Scenario: pathMatches('/auth/login') && methodIs('post')
    * def email = normalizeEmail(request.email)
    * def password = request.password
    * def account = getAccount(email)
    * def result = {}
    * eval
      """
      if (isBlank(email) || isBlank(password)) {
        result.status = 400;
        result.body = { code: 'VALIDATION_ERROR', message: 'El correo y la contraseña son obligatorios.' };
      } else if (!isValidEmail(email)) {
        result.status = 400;
        result.body = { code: 'VALIDATION_ERROR', message: 'El formato del correo no es válido.' };
      } else if (!account) {
        result.status = 401;
        result.body = genericError();
      } else if (account.status == 'LOCKED') {
        result.status = 423;
        result.body = lockedError();
      } else if (account.password != password) {
        account.failedAttempts = account.failedAttempts + 1;
        if (account.failedAttempts >= data.maxFailedAttempts) {
          account.status = 'LOCKED';
          registerEvent('ACCOUNT_LOCKED', email);
          result.status = 423;
          result.body = lockedError();
        } else {
          result.status = 401;
          result.body = genericError();
        }
        saveAccount(account);
      } else {
        account.failedAttempts = 0;
        saveAccount(account);
        var token = newToken();
        result.status = 200;
        result.body = { token: token, tokenType: 'Bearer', redirectUrl: '/feed', user: { email: account.email, firstName: account.firstName } };
        result.cookie = sessionCookie(token, request.rememberMe == true);
      }
      """
    * def responseStatus = result.status
    * def response = result.body
    * def responseHeaders = result.cookie ? { 'Set-Cookie': result.cookie } : {}

  # ---------- Verificación adicional (captcha en modo de prueba) ----------
  Scenario: pathMatches('/auth/verify') && methodIs('post')
    * def email = normalizeEmail(request.email)
    * def account = getAccount(email)
    * def ok = account != null && account.status == 'LOCKED' && request.captchaToken == data.captchaTestToken
    * if (ok) { account.status = 'ACTIVE'; account.failedAttempts = 0; saveAccount(account); registerEvent('ACCOUNT_UNLOCKED', email) }
    * def responseStatus = ok ? 200 : 400
    * def response = ok ? { status: 'ACTIVE' } : { code: 'VERIFICATION_FAILED', message: 'No se pudo completar la verificación.' }

  # ---------- Soporte QA: estado de la cuenta ----------
  Scenario: pathMatches('/qa/accounts/{email}') && methodIs('get')
    * def account = getAccount(normalizeEmail(pathParams.email))
    * def responseStatus = account ? 200 : 404
    * def response = account ? { email: account.email, status: account.status, failedAttempts: account.failedAttempts } : { code: 'NOT_FOUND' }

  # ---------- Soporte QA: eventos de seguridad ----------
  Scenario: pathMatches('/qa/security-events') && methodIs('get')
    * def email = normalizeEmail(paramValue('email'))
    * def response = karate.filter(store.events(), function(e) { return e.email == email })

  # ---------- Cualquier otra ruta ----------
  Scenario:
    * def responseStatus = 404
    * def response = { code: 'NOT_FOUND' }
