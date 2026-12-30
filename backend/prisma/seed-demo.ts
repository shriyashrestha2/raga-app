// Fake data for filming a demo: made-up people, no contact details, messages
// or videos. Run with `npm run demo`, which uses its own prisma/demo.db.
import { PrismaClient, type Role } from "@prisma/client";

if (!process.env.DATABASE_URL?.endsWith("demo.db")) {
  throw new Error("seed-demo.ts wipes the database, so it only runs against demo.db. Use `npm run demo`.");
}
const prisma = new PrismaClient();
const now = new Date();

/** A day in next month at a local time, so sessions are always upcoming. */
const next = (day: number, hour: number, minute = 0) => new Date(now.getFullYear(), now.getMonth() + 1, day, hour, minute);
/** Date-only values are stored as midnight UTC. */
const nextDay = (day: number) => new Date(Date.UTC(now.getFullYear(), now.getMonth() + 1, day));
const pastDay = (daysAgo: number) => new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate() - daysAgo));
const past = (daysAgo: number, hour: number) => new Date(now.getFullYear(), now.getMonth(), now.getDate() - daysAgo, hour);
const hoursAgo = (h: number) => new Date(now.getTime() - h * 3_600_000);

const people: [id: string, name: string, role: Role, year: string, major: string][] = [
  ["anika", "Anika Rao", "CAPTAIN", "Senior", "Biology"],
  ["rohan", "Rohan Mehta", "FINANCE", "Junior", "Economics"],
  ["leela", "Leela Nair", "PRODUCTION", "Junior", "Design"],
  ["dev", "Dev Malhotra", "LOGISTICS", "Senior", "Civil Engineering"],
  ["tara", "Tara Kapoor", "PR", "Sophomore", "Communications"],
  ["arjun", "Arjun Bhatt", "RETURNER", "Junior", "Computer Science"],
  ["isha", "Isha Varma", "RETURNER", "Sophomore", "Psychology"],
  ["kabir", "Kabir Sethi", "RETURNER", "Senior", "Finance"],
  ["meera", "Meera Joshi", "RETURNER", "Sophomore", "Public Health"],
  ["nikhil", "Nikhil Das", "NEWBIE", "Freshman", "Mathematics"],
  ["pooja", "Pooja Iyer", "NEWBIE", "Freshman", "Chemistry"],
  ["zara", "Zara Khan", "NEWBIE", "Freshman", "Journalism"],
];
const id = (key: string) => `demo-${key}`;

async function main() {
  await prisma.teamInfo.deleteMany();
  await prisma.update.deleteMany();
  await prisma.fine.deleteMany();
  await prisma.fund.deleteMany();
  await prisma.quota.deleteMany();
  await prisma.rsvp.deleteMany();
  await prisma.practiceAttendance.deleteMany();
  await prisma.practice.deleteMany();
  await prisma.reminder.deleteMany();
  await prisma.calendarEvent.deleteMany();
  await prisma.choreoReminder.deleteMany();
  await prisma.user.deleteMany();

  await prisma.user.createMany({
    data: people.map(([key, name, role, year, major]) => ({
      id: id(key), name, role, year, major,
      initials: name.split(" ").map((part) => part[0]).join(""),
    })),
  });
  await prisma.teamInfo.create({
    data: { teamName: "RU RAGA", season: "Spring 2027", description: "Rutgers University's Bollywood fusion dance team." },
  });

  const dancers = people.map(([key]) => key).filter((key) => key !== "anika");
  const session = async (
    date: Date, focus: string, location: string,
    opts: { reminder?: string; props?: boolean; no?: Record<string, string>; pending?: string[] } = {},
  ) =>
    prisma.practice.create({
      data: {
        date, focus, location, reminder: opts.reminder, kind: opts.props ? "PROPS_DAY" : "PRACTICE",
        rsvps: {
          create: dancers.filter((key) => !opts.pending?.includes(key)).map((key) => ({
            userId: id(key), response: opts.no?.[key] ? "NO" as const : "YES" as const, reason: opts.no?.[key],
          })),
        },
      },
    });

  const older = [
    await session(past(8, 19), "Set 1 Cleaning", "College Ave Gym, Studio A"),
    await session(past(4, 18), "Set 2 Transitions", "Livingston Rec Center, Studio B"),
  ];
  for (const practice of older) {
    await prisma.practiceAttendance.createMany({
      data: people.map(([key], i) => ({
        practiceId: practice.id, userId: id(key), markedById: id("anika"),
        status: i === 7 ? "ABSENT" as const : i === 10 ? "LATE" as const : "PRESENT" as const,
      })),
    });
  }
  // Left unmarked: this is the one attendance opens on.
  await session(past(1, 19), "Set 3 Formation Drill", "College Ave Gym, Studio A");

  await session(next(4, 19), "Full Run-Through", "Livingston Rec Center, Studio B", {
    reminder: "Bring water and knee pads", no: { kabir: "Night class until 9" }, pending: ["zara", "pooja"],
  });
  await session(next(6, 15), "Dupatta + Prop Prep", "Douglass Student Center", {
    props: true, no: { arjun: "Work shift" }, pending: ["nikhil"],
  });
  await session(next(8, 19), "Set 3 Lifts + Spacing", "College Ave Gym, Studio A", { pending: ["meera", "zara"] });
  await session(next(11, 18), "Sets 1–3 Polish", "Livingston Rec Center, Studio B", { pending: ["isha"] });
  await session(next(15, 18), "Dress Rehearsal", "College Ave Gym, Studio A", { reminder: "Full costume and makeup" });

  await prisma.calendarEvent.createMany({
    data: ([
      [5, "FINANCE", "Budget meeting"], [8, "PRODUCTION", "Costume fitting"], [9, "SOCIAL", "Team dinner"],
      [13, "FINANCE", "Dues deadline"], [14, "LOGISTICS", "Travel forms due"], [16, "CAPTAINS", "Winter Showcase"],
      [19, "SOCIAL", "Movie night"], [22, "PRODUCTION", "Video shoot"], [27, "FINANCE", "Spring budget review"],
    ] as const).map(([day, category, label]) => ({ date: nextDay(day), category, label, createdById: id("anika") })),
  });
  await prisma.reminder.create({
    data: { title: "Submit costume measurements", date: next(8, 17), category: "PRODUCTION", type: "TASK", createdById: id("leela") },
  });
  await prisma.reminder.create({
    data: {
      title: "Coming to team dinner?", date: next(9, 19), category: "SOCIAL", type: "RSVP", createdById: id("tara"),
      rsvps: { create: ["rohan", "leela", "isha", "meera", "zara"].map((key) => ({ userId: id(key), response: "YES" as const })) },
    },
  });
  await prisma.update.createMany({
    data: [
      { authorId: id("anika"), tag: "ANNOUNCEMENT", content: "We're confirmed for the Winter Showcase! Full run-through on Monday, so please be on time.", createdAt: hoursAgo(3) },
      { authorId: id("leela"), tag: "COSTUME_LOGISTICS", content: "New dupattas have arrived. Pick yours up at Props Day.", createdAt: hoursAgo(2) },
    ],
  });
  await prisma.choreoReminder.createMany({
    data: [
      { label: "Block the final formation for Set 3", kind: "FORMATION", createdById: id("anika") },
      { label: "Review notes from last practice", kind: "CHOREO_NOTE", createdById: id("anika") },
    ],
  });

  await prisma.fund.createMany({
    data: ([
      ["Alumni Donations", 140000, 48], ["Bake Sale", 68000, 35], ["Member Dues", 96000, 27],
      ["Restaurant Night", 45500, 14], ["Holiday Gram Sale", 31000, 6],
    ] as const).map(([source, amountCents, daysAgo]) => ({ source, amountCents, dateAdded: pastDay(daysAgo), createdById: id("rohan") })),
  });
  const quotas: [string, [string, number][]][] = [
    ["arjun", [["Bake Sale", 90], ["Restaurant Night", 60]]],
    ["isha", [["Bake Sale", 120], ["Holiday Gram Sale", 80]]],
    ["kabir", [["Restaurant Night", 75]]],
    ["meera", [["Bake Sale", 110], ["Holiday Gram Sale", 45]]],
    ["nikhil", [["Holiday Gram Sale", 50]]],
  ];
  for (const [key, contributions] of quotas) {
    await prisma.quota.create({
      data: {
        userId: id(key), label: "Fundraising quota", unit: "USD", targetValue: 200, dueDate: nextDay(29), createdById: id("rohan"),
        currentValue: contributions.reduce((sum, [, amount]) => sum + amount, 0),
        contributions: { create: contributions.map(([event, amount]) => ({ event, amount, createdById: id("rohan") })) },
      },
    });
  }
}

main().finally(() => prisma.$disconnect());
