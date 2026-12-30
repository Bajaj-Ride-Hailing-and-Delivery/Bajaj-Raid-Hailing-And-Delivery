const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { after, before, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const { get, ref, set } = require("firebase/database");

const projectId = "demo-smart-bajaj-rules";
let testEnvironment;

before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, "..", "database.rules.json"),
    "utf8",
  );
  testEnvironment = await initializeTestEnvironment({
    projectId,
    database: { rules },
  });
});

after(async () => {
  await testEnvironment?.cleanup();
});

test("denies unauthenticated profile and location access", async () => {
  const database = testEnvironment.unauthenticatedContext().database();

  await assertFails(get(ref(database, "users/passenger-1")));
  await assertFails(get(ref(database, "drivers/driver-1")));
  await assertFails(get(ref(database, "onlineDrivers")));
  await assertFails(
    set(ref(database, "users/passenger-1"), { name: "Passenger" }),
  );
  await assertFails(
    set(ref(database, "drivers/driver-1"), { name: "Driver" }),
  );
  await assertFails(
    set(ref(database, "onlineDrivers/driver-1"), {
      latitude: 10.3357,
      longitude: 37.7285,
      timestamp: Date.now(),
    }),
  );
});

test("limits user and driver profiles to their owner", async () => {
  const passengerDb = testEnvironment
    .authenticatedContext("passenger-1")
    .database();
  const driverDb = testEnvironment
    .authenticatedContext("driver-1")
    .database();

  await assertSucceeds(
    set(ref(passengerDb, "users/passenger-1"), { name: "Passenger" }),
  );
  await assertSucceeds(get(ref(passengerDb, "users/passenger-1")));
  await assertFails(get(ref(passengerDb, "users/passenger-2")));
  await assertFails(
    set(ref(passengerDb, "users/passenger-2"), { name: "Other passenger" }),
  );

  await assertSucceeds(
    set(ref(driverDb, "drivers/driver-1"), { name: "Driver" }),
  );
  await assertSucceeds(get(ref(driverDb, "drivers/driver-1")));
  await assertFails(get(ref(driverDb, "drivers/driver-2")));
  await assertFails(
    set(ref(driverDb, "drivers/driver-2"), { name: "Other driver" }),
  );
});

test("allows authenticated map reads and only valid owner location writes", async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await set(ref(context.database(), "onlineDrivers/driver-1"), {
      latitude: 10.3357,
      longitude: 37.7285,
      timestamp: Date.now(),
    });
  });

  const passengerDb = testEnvironment
    .authenticatedContext("passenger-1")
    .database();
  const driverDb = testEnvironment
    .authenticatedContext("driver-1")
    .database();
  const otherDriverDb = testEnvironment
    .authenticatedContext("driver-2")
    .database();
  const validLocation = {
    latitude: 10.34,
    longitude: 37.73,
    heading: 270,
    timestamp: Date.now(),
  };
  const locationWithoutHeading = {
    latitude: 10.34,
    longitude: 37.73,
    timestamp: Date.now(),
  };

  await assertSucceeds(get(ref(passengerDb, "onlineDrivers")));
  await assertSucceeds(
    set(ref(driverDb, "onlineDrivers/driver-1"), locationWithoutHeading),
  );
  await assertSucceeds(
    set(ref(driverDb, "onlineDrivers/driver-1"), validLocation),
  );
  await assertFails(
    set(ref(otherDriverDb, "onlineDrivers/driver-1"), validLocation),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      ...validLocation,
      latitude: 91,
    }),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      ...validLocation,
      longitude: -181,
    }),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      ...validLocation,
      heading: 361,
    }),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      latitude: 10.34,
      longitude: 37.73,
      timestamp: "now",
    }),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      latitude: 10.34,
      timestamp: Date.now(),
    }),
  );
  await assertFails(
    set(ref(driverDb, "onlineDrivers/driver-1"), {
      ...validLocation,
      isAdmin: true,
    }),
  );
});
