@db
Feature: Conexión a la base de datos PostgreSQL local

  # Requiere el contenedor "karate-postgres" levantado (BD karate_db, usuario karate).
  # Ejecutar con: mvn test -Dtest=DatabaseRunner

  Background:
    * def Db = Java.type('utils.DbUtils')

  @smoke
  Scenario: Conexión válida a la base de datos
    * match Db.isConnected() == true

  Scenario: Información de la base de datos
    * def info = Db.getDatabaseInfo()
    * match info.product == 'PostgreSQL'
    * match info.database == 'karate_db'
    * match info.user == 'karate'
    * match info.version == '#string'

  Scenario: Consulta simple
    * def result = Db.queryOne('select 1 as ok')
    * match result.ok == 1

  Scenario: Conteo de la tabla users
    * def result = Db.queryOne('select count(*) as total from users')
    * match result.total == 3

  Scenario: Consulta parametrizada por username
    * def result = Db.queryOne('select * from users where username = ?', ['Bret'])
    * match result.name == 'Leanne Graham'
    * match result.email == 'Sincere@april.biz'

  Scenario: Esquema de las filas de users
    * def result = Db.query('select id, name, username, email, created_at from users order by id')
    * match result == '#[3]'
    * match each result == { id: '#number', name: '#string', username: '#string', email: '#string', created_at: '#string' }
    * match result[*].username == ['Bret', 'Antonette', 'Samantha']

  Scenario Outline: Usuario por username - <username>
    * def result = Db.queryOne('select name, email from users where username = ?', ['<username>'])
    * match result.name == '<name>'
    * match result.email == '<email>'

    Examples:
      | username  | name             | email             |
      | Bret      | Leanne Graham    | Sincere@april.biz |
      | Antonette | Ervin Howell     | Shanna@melissa.tv |
      | Samantha  | Clementine Bauch | Nathan@yesenia.net |
