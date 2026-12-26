CREATE TABLE users (
    id         INTEGER      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(255) NOT NULL UNIQUE,
    password   VARCHAR(255) NOT NULL,          -- hashed, never plain text
    role       VARCHAR(20)  NOT NULL DEFAULT 'attendee'
               CHECK (role IN ('attendee', 'organizer')),
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE events (
    id              INTEGER       GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title           VARCHAR(200)  NOT NULL,
    description     TEXT          NOT NULL,
    category        VARCHAR(50)   NOT NULL,
    date            TIMESTAMPTZ   NOT NULL,
    location        VARCHAR(200)  NOT NULL,
    total_seats     INTEGER       NOT NULL CHECK (total_seats > 0),
    available_seats INTEGER       NOT NULL,
    price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    organizer_id    INTEGER       NOT NULL REFERENCES users(id),
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CHECK (available_seats BETWEEN 0 AND total_seats)
);