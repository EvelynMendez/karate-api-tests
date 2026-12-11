@ignore
Feature: Intento de login reutilizable

  # Uso: call read('login-attempt.feature') { authUrl, email, password }
  # Con un arreglo de argumentos, Karate lo llama una vez por elemento (en orden).

  Scenario:
    Given url authUrl
    And path 'auth', 'login'
    And request { email: '#(email)', password: '#(password)' }
    When method post
    * def status = responseStatus
    * def body = response
