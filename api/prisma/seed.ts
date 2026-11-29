/**
 * Seeds vaccines and FICTITIOUS demo data. Dates are relative to today so the demo always has
 * doses that are due soon, overdue and waiting for verification. Re-running wipes demo data.
 *
 * Demo logins (OTP 123456 in development):
 *   9800000001  Sita Shrestha   parent of Aarav (9 wks) and Anu (22 months)
 *   9800000002  Rita Magar      parent of Prakriti (4 months, overdue)
 *   9800000003  Hari Adhikari   in-charge, Ward 5 Health Post (code 4F7K2Q)
 *   9800000004  Kamala Tamang   FCHV, Ward 5 Health Post
 *   9800000005  (new parent)    Nabin was registered by Kamala with this number -> "We found your child"
 *   9800000006  Khop Admin      approves health posts
 */
import { PrismaClient, type DoseStatus } from '@prisma/client';
import { VACCINES } from '../src/lib/vaccines.js';
import { buildSchedule } from '../src/lib/schedule.js';
import { addDays, addMonths, todayInNepal } from '../src/lib/dates.js';

const prisma = new PrismaClient();

async function main() {
  // Vaccines (upsert so ids stay stable).
  for (const v of VACCINES) {
    await prisma.vaccine.upsert({ where: { id: v.id }, create: v, update: v });
  }

  // Wipe demo data (order matters for foreign keys).
  await prisma.$transaction([
    prisma.reminderDispatch.deleteMany(),
    prisma.message.deleteMany(),
    prisma.vaccinationSession.deleteMany(),
    prisma.notification.deleteMany(),
    prisma.dose.deleteMany(),
    prisma.guardianship.deleteMany(),
    prisma.child.deleteMany(),
    prisma.staffMembership.deleteMany(),
    prisma.healthPost.deleteMany(),
    prisma.device.deleteMany(),
    prisma.refreshToken.deleteMany(),
    prisma.otpCode.deleteMany(),
    prisma.smsLog.deleteMany(),
    prisma.reminderSetting.deleteMany(),
    prisma.user.deleteMany(),
  ]);

  const user = (phone: string, name: string | null, role: 'parent' | 'staff' | 'admin', language: 'en' | 'ne' = 'en') =>
    prisma.user.create({ data: { phone, name, role, language, reminderSetting: { create: {} } } });

  const sita = await user('9800000001', 'Sita Shrestha', 'parent');
  const rita = await user('9800000002', 'Rita Magar', 'parent', 'ne');
  const hari = await user('9800000003', 'Hari Prasad Adhikari', 'staff');
  const kamala = await user('9800000004', 'Kamala Tamang', 'staff', 'ne');
  const admin = await user('9800000006', 'Khop Admin', 'admin');

  const ward5 = await prisma.healthPost.create({
    data: {
      name: 'Ward 5 Health Post', nameNe: 'वडा ५ स्वास्थ्य चौकी', postType: 'Health Post', ward: 5,
      municipality: 'Tokha Municipality', district: 'Kathmandu', province: 'Bagmati', phone: '014000005',
      latitude: 27.7539, longitude: 85.3283, vaccinationDays: 'Sun–Fri, 10 AM – 2 PM',
      joinCode: '4F7K2Q', status: 'approved', approvedAt: new Date(), createdById: hari.id,
    },
  });
  const others = [
    { name: 'Ward 4 Health Post', nameNe: 'वडा ४ स्वास्थ्य चौकी', ward: 4, latitude: 27.7461, longitude: 85.3197, joinCode: 'W4HP7X', phone: '014000004' },
    { name: 'Urban Health Centre', nameNe: 'शहरी स्वास्थ्य केन्द्र', ward: 2, latitude: 27.7402, longitude: 85.3330, joinCode: 'UHC2M9', phone: '014000002', postType: 'Urban Health Centre' },
    { name: 'District Hospital – Immunisation room', nameNe: 'जिल्ला अस्पताल – खोप कक्ष', ward: 1, latitude: 27.7172, longitude: 85.3240, joinCode: 'DH1R8K', phone: '014000001', postType: 'Hospital' },
  ];
  for (const o of others) {
    await prisma.healthPost.create({
      data: {
        postType: 'Health Post', ...o, municipality: 'Tokha Municipality', district: 'Kathmandu', province: 'Bagmati',
        vaccinationDays: 'Sun–Fri, 10 AM – 2 PM', status: 'approved', approvedAt: new Date(), createdById: admin.id,
      },
    });
  }
  // A pending registration so the admin approval flow can be shown.
  const pendingIncharge = await user('9800000007', 'Gita Thapa', 'staff');
  await prisma.healthPost.create({
    data: {
      name: 'Ward 9 Health Post', ward: 9, municipality: 'Tokha Municipality', district: 'Kathmandu',
      joinCode: 'W9PEND', status: 'pending', createdById: pendingIncharge.id,
      memberships: { create: { userId: pendingIncharge.id, role: 'incharge', status: 'approved', decidedAt: new Date() } },
    },
  });

  await prisma.staffMembership.createMany({
    data: [
      { userId: hari.id, healthPostId: ward5.id, role: 'incharge', status: 'approved', decidedAt: new Date() },
      { userId: kamala.id, healthPostId: ward5.id, role: 'fchv', ward: 5, status: 'approved', decidedById: hari.id, decidedAt: new Date() },
    ],
  });

  const today = todayInNepal();
  const vaccines = await prisma.vaccine.findMany({ orderBy: { sortOrder: 'asc' } });

  /** Creates a child with doses; `state` decides each dose's status by vaccine id. */
  async function child(o: {
    name: string; sex: 'boy' | 'girl'; dob: Date; guardianPhone: string; guardianName: string; relation?: string;
    guardianUserId?: string; registeredById?: string; ward?: number;
    state: (vaccineId: string, dueDate: Date) => DoseStatus;
  }) {
    const c = await prisma.child.create({
      data: {
        name: o.name, sex: o.sex, dobAd: o.dob, guardianPhone: o.guardianPhone, guardianName: o.guardianName,
        guardianRelation: o.relation ?? 'mother', healthPostId: ward5.id, registeredById: o.registeredById, ward: o.ward ?? 5,
        ...(o.guardianUserId ? { guardianships: { create: { userId: o.guardianUserId, relation: o.relation ?? 'mother' } } } : {}),
      },
    });
    for (const p of buildSchedule(o.dob, vaccines)) {
      const status = o.state(p.vaccineId, p.dueDate);
      const given = status === 'verified' || status === 'given_by_parent';
      const givenDate = given ? (p.dueDate > today ? today : addDays(p.dueDate, 1)) : null;
      await prisma.dose.create({
        data: {
          childId: c.id, vaccineId: p.vaccineId, dueDate: p.dueDate, status,
          givenDate, givenPlace: given ? ward5.name : null,
          recordedById: status === 'given_by_parent' ? o.guardianUserId : status === 'verified' ? kamala.id : null,
          recordedAt: given ? new Date() : null,
          verifiedById: status === 'verified' ? kamala.id : null,
          verifiedAt: status === 'verified' ? new Date() : null,
          lotNumber: status === 'verified' ? `LOT-${p.vaccineId}-24` : null,
        },
      });
    }
    return c;
  }

  const open = (due: Date): DoseStatus => (due < today ? 'missed' : 'due');

  // Aarav, 9 weeks + 3 days: BCG verified, 6-week doses marked by Sita (to verify), 10-week doses due in 4 days.
  const aarav = await child({
    name: 'Aarav Shrestha', sex: 'boy', dob: addDays(today, -66), guardianPhone: sita.phone, guardianName: sita.name!,
    guardianUserId: sita.id, registeredById: kamala.id,
    state: (id, due) => (id === 'BCG' ? 'verified' : ['OPV1', 'PENTA1', 'PCV1', 'ROTA1', 'FIPV1'].includes(id) ? 'given_by_parent' : open(due)),
  });
  // Anu, 22 months: everything verified (vaccine card demo).
  const anu = await child({
    name: 'Anu Shrestha', sex: 'girl', dob: addMonths(today, -22), guardianPhone: sita.phone, guardianName: sita.name!,
    guardianUserId: sita.id, registeredById: kamala.id, state: () => 'verified',
  });
  // Prakriti, 4 months: 14-week doses 12 days late.
  const prakriti = await child({
    name: 'Prakriti Magar', sex: 'girl', dob: addDays(today, -110), guardianPhone: rita.phone, guardianName: rita.name!,
    guardianUserId: rita.id, registeredById: kamala.id,
    state: (id, due) => (due < addDays(today, -30) ? 'verified' : open(due)),
  });
  // Nabin, ~9 months: registered by Kamala; his mother (9800000005) has not used Khop yet.
  await child({
    name: 'Nabin Gurung', sex: 'boy', dob: addDays(addMonths(today, -9), 2), guardianPhone: '9800000005',
    guardianName: 'Maya Gurung', registeredById: kamala.id,
    state: (id, due) => (due < today ? 'verified' : 'due'),
  });

  // A few notifications so P9 is not empty.
  await prisma.notification.createMany({
    data: [
      {
        userId: sita.id, type: 'reminder_due',
        titleEn: "Aarav's 10-week vaccines are in 4 days", titleNe: 'आरवको १० हप्ताको खोप ४ दिनमा छ',
        bodyEn: 'OPV 2, Penta 2, PCV 2, Rota 2 · Ward 5 Health Post', bodyNe: 'ओपीभी २, पेन्टा २, पीसीभी २, रोटा २ · वडा ५ स्वास्थ्य चौकी',
        data: { route: `/schedule/${aarav.id}` },
      },
      {
        userId: sita.id, type: 'dose_verified', readAt: new Date(),
        titleEn: "Ward 5 Health Post verified Anu's vaccines", titleNe: 'वडा ५ स्वास्थ्य चौकीले अनुको खोप प्रमाणित गर्यो',
        bodyEn: 'All 18 doses are on the official record.', bodyNe: 'सबै १८ खोप आधिकारिक रेकर्डमा छन्।',
        data: { route: `/card/${anu.id}` },
      },
      {
        userId: rita.id, type: 'reminder_overdue',
        titleEn: "Prakriti's vaccines are 12 days late", titleNe: 'प्रकृतिको खोप १२ दिन ढिला भयो',
        bodyEn: 'OPV 3, Penta 3, fIPV 2 · Ward 5 Health Post', bodyNe: 'ओपीभी ३, पेन्टा ३, एफआईपीभी २ · वडा ५ स्वास्थ्य चौकी',
        data: { route: `/schedule/${prakriti.id}` },
      },
    ],
  });

  // Chat and sessions (stretch goals) demo rows.
  await prisma.message.createMany({
    data: [
      { healthPostId: ward5.id, parentUserId: rita.id, senderId: kamala.id, body: 'Namaste! There is a vaccination session this Friday, 10 AM – 2 PM. Please bring Prakriti and her card.', createdAt: addDays(new Date(), -1) },
      { healthPostId: ward5.id, parentUserId: rita.id, senderId: rita.id, body: 'Thank you, we will come on Friday.', createdAt: new Date() },
      { healthPostId: ward5.id, parentUserId: sita.id, senderId: hari.id, body: "Namaste! Aarav's 10-week vaccines are due soon. See you at the health post.", createdAt: addDays(new Date(), -2) },
    ],
  });
  const nextFriday = addDays(today, ((5 - today.getUTCDay() + 7) % 7) || 7);
  await prisma.vaccinationSession.createMany({
    data: [
      { healthPostId: ward5.id, date: nextFriday, startTime: '10:00', endTime: '14:00', place: 'Ward 5 Health Post' },
      { healthPostId: ward5.id, date: addDays(nextFriday, 7), startTime: '10:00', endTime: '13:00', place: 'Ward 5 community hall (outreach)' },
    ],
  });

  console.log('Seeded: 4 children, 5 health posts (1 pending), demo users 9800000001-07 (OTP 123456 in dev).');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
