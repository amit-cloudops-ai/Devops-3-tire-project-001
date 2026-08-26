-- Run this against the UserDB database on RDS before first login/register.
-- The original repo ships no SQL script — this was created manually to
-- match the app's actual insert/query columns.

CREATE TABLE IF NOT EXISTS Employee (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    username VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    regdate DATETIME DEFAULT CURRENT_TIMESTAMP
);
