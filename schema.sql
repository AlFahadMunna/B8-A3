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



CREATE TABLE bookings (
    id             INTEGER       GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id       INTEGER       NOT NULL REFERENCES events(id),
    attendee_id    INTEGER       NOT NULL REFERENCES users(id),
    tickets_booked INTEGER       NOT NULL CHECK (tickets_booked >= 1),
    total_price    NUMERIC(10,2) NOT NULL CHECK (total_price >= 0),
    status         VARCHAR(20)   NOT NULL DEFAULT 'confirmed'
                   CHECK (status IN ('confirmed', 'cancelled')),
    created_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ   NOT NULL DEFAULT now()
);


CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END $$;

CREATE TRIGGER users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER events_updated_at BEFORE UPDATE ON events
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER bookings_updated_at BEFORE UPDATE ON bookings
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();



CREATE FUNCTION set_initial_seats() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.available_seats := COALESCE(NEW.available_seats, NEW.total_seats);
    RETURN NEW;
END $$;

CREATE TRIGGER events_initial_seats BEFORE INSERT ON events
    FOR EACH ROW EXECUTE FUNCTION set_initial_seats();

    CREATE FUNCTION book_tickets(p_event INTEGER, p_user INTEGER, p_tickets INTEGER)
RETURNS INTEGER LANGUAGE plpgsql AS $$
DECLARE
    v_price  NUMERIC(10,2);
    v_new_id INTEGER;
BEGIN
    UPDATE events
    SET available_seats = available_seats - p_tickets
    WHERE id = p_event
      AND available_seats >= p_tickets
      AND organizer_id <> p_user
    RETURNING price INTO v_price;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Booking rejected: no such event, not enough seats, or own event';
    END IF;

    INSERT INTO bookings (event_id, attendee_id, tickets_booked, total_price)
    VALUES (p_event, p_user, p_tickets, p_tickets * v_price)
    RETURNING id INTO v_new_id;

    RETURN v_new_id;
END $$;


CREATE FUNCTION handle_status_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'cancelled' THEN
        RAISE EXCEPTION 'A cancelled booking cannot be confirmed again';
    END IF;

    UPDATE events
    SET available_seats = available_seats + OLD.tickets_booked
    WHERE id = OLD.event_id;

    RETURN NEW;
END $$;

CREATE TRIGGER bookings_status_change BEFORE UPDATE OF status ON bookings
    FOR EACH ROW WHEN (OLD.status <> NEW.status)
    EXECUTE FUNCTION handle_status_change();
