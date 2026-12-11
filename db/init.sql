-- Esquema y datos semilla para las pruebas de BD con Karate.
-- Lo ejecuta la imagen de Postgres al crear el contenedor por primera vez.

CREATE TABLE IF NOT EXISTS users (
    id         SERIAL PRIMARY KEY,
    name       VARCHAR(100) NOT NULL,
    username   VARCHAR(50)  UNIQUE NOT NULL,
    email      VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT now()
);

INSERT INTO users (name, username, email) VALUES
    ('Leanne Graham',    'Bret',      'Sincere@april.biz'),
    ('Ervin Howell',     'Antonette', 'Shanna@melissa.tv'),
    ('Clementine Bauch', 'Samantha',  'Nathan@yesenia.net');
