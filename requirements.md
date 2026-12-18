I need to build a simple Rails API.

There are three routes:

- `GET`, which should list all users
- `POST`, which should create a user
- `PATCH`, which should update a user

A `User` has three attributes:

- First name
- Last name
- Date of Birth

The API should be protected; authentication and authorisation is required.

# Considerations

- Endpoints should have versions and follow REST-ful conventions.
- Implementation should strive for decoupling as much as possible; models should serve as an interface to persistence rather than contain all domain logic within them
- Implementation should have unit tests and integration tests
- There should be a functionality to log in and log out. There is no requirement to sign-up; this should be handled by a script to seed the database.
- There should be a very basic SPA frontend that consumes the API.
- The app should be executable via Docker.
