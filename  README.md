# EventHive: Database Design and SQL Queries

EventHive is a PostgreSQL database for an event booking platform. Users book tickets, organizers run events, and SQL reports show booking history, never-booked events, available tech events and ticket revenue.

## Files

| File          | Purpose                                                       |
| ------------- | ------------------------------------------------------------- |
| `schema.sql`  | Tables, constraints, triggers and the `book_tickets` function |
| `queries.sql` | The four report queries                                       |
| `README.md`   | Project overview and table relationships                      |

## Tables

- **users**: `id`, `name`, `email` (unique), `password` (hashed), `role` (`attendee` by default, or `organizer`)
- **events**: `id`, `title`, `description`, `category`, `date`, `location`, `total_seats`, `available_seats`, `price`, `organizer_id`
- **bookings**: `id`, `event_id`, `attendee_id`, `tickets_booked`, `total_price`, `status` (`confirmed` by default, or `cancelled`)

Every table also has `created_at` and `updated_at`.

## Table relationships

| Relationship                                  | Forward | Reverse | Meaning                                                                  |
| --------------------------------------------- | :-----: | :-----: | ------------------------------------------------------------------------ |
| User organizes events (`events.organizer_id`) |   1:N   |   N:1   | An organizer can run zero or more events. Each event has one organizer.  |
| User makes bookings (`bookings.attendee_id`)  |   1:N   |   N:1   | A user can make zero or more bookings. Each booking belongs to one user. |
| Event receives bookings (`bookings.event_id`) |   1:N   |   N:1   | An event can have zero or more bookings. Each booking is for one event.  |

Attendance is **many-to-many**: a user can attend many events and an event can have many attendees. The `bookings` table connects them. The organizer relationship is separate.

## Business rules and how the design affects results

- `total_price` is stored on each booking, so a later price change does not alter earlier totals or revenue.
- Cancelled bookings stay in the table. They appear in the booking history and count as history in Query 2, but Query 4 excludes them.
- Query 4 groups by event `id`, so two events with the same title stay separate.
- `CHECK` constraints limit roles, statuses, prices, capacity, ticket counts and available seats.
- `book_tickets` rejects a booking if seats are too few or the user organizes the event.
- Cancelling a booking restores its seats, keeps the record, and cannot be undone.

## ERD

[EventHive ERD](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=modern&highlight=0000ff&edit=_blank&layers=1&nav=1&title=eventhive-erd.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D17EB_OfUfOEpsTrLypOYzpCI3d1BKMrat%26export%3Ddownload)
