/**
 * Seeds vaccines and FICTITIOUS demo data. Dates are relative to today so the demo always has
 * doses that are due soon, overdue and waiting for verification. Re-running wipes demo data.
 *
 * Demo logins (password DEMO_PASSWORD, default "khop1234"; registration OTP 123456 in development):
 *   9800000001  Sita Shrestha   parent of Aarav (9 wks) and Anu (22 months)           Parent login
 *   9800000002  Rita Magar      parent of Prakriti (overdue) and Sujal (3 years)      Parent login
 *   9800000003  Hari Adhikari   in-charge, Ward 5 Health Post                         Health post login
 *   9800000004  Kamala Tamang   FCHV, Ward 5 Health Post                              Health post login
 *   9800000008  Bishnu Karki    health worker, Ward 5; temporary password temp-2345,  Health post login
 *                               must set a new one at first login
 *   9800000007  Gita Thapa      in-charge of Ward 9 Health Post, waiting for approval Health post login
 *   ADMIN_EMAIL / ADMIN_PHONE   Khop admin, password ADMIN_PASSWORD from .env          Admin login
 * Not registered yet (use to demo registration): 9800000005 (Nabin was registered by Kamala with this number,
 * so he is linked automatically), 9800000009 (new parent), 9800000010 (new in-charge), 9800000011 (new worker).
 */
import { PrismaClient, type DoseStatus, type UserRole } from '@prisma/client';
import bcrypt from 'bcryptjs';
import { VACCINES } from '../src/lib/vaccines.js';
import { buildSchedule } from '../src/lib/schedule.js';
import { addDays, addMonths, todayInNepal } from '../src/lib/dates.js';

const prisma = new PrismaClient();

const DEMO_PASSWORD = process.env.DEMO_PASSWORD || 'khop1234';
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD ?? '';
const ADMIN_PHONE = process.env.ADMIN_PHONE || '9800000006';
const ADMIN_EMAIL = (process.env.ADMIN_EMAIL || '').toLowerCase() || null;

async function main() {
  if (ADMIN_PASSWORD.length < 8) {
    throw new Error('Set ADMIN_PASSWORD (at least 8 characters) in api/.env before seeding. See .env.example.');
  }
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
    prisma.user.updateMany({ data: { preferredHealthPostId: null } }),
    prisma.healthPost.deleteMany(),
    prisma.device.deleteMany(),
    prisma.refreshToken.deleteMany(),
    prisma.otpCode.deleteMany(),
    prisma.smsLog.deleteMany(),
    prisma.reminderSetting.deleteMany(),
    prisma.user.deleteMany(),
  ]);

  const demoHash = await bcrypt.hash(DEMO_PASSWORD, 10);
  const user = async (
    phone: string, name: string, role: UserRole, language: 'en' | 'ne' = 'en',
    extra: { password?: string; mustChangePassword?: boolean; email?: string | null; relationship?: string } = {},
  ) =>
    prisma.user.create({
      data: {
        phone, name, role, language, email: extra.email ?? null, relationship: extra.relationship,
        passwordHash: extra.password ? await bcrypt.hash(extra.password, 10) : demoHash,
        mustChangePassword: extra.mustChangePassword ?? false,
        phoneVerifiedAt: new Date(), reminderSetting: { create: {} },
      },
    });

  const admin = await user(ADMIN_PHONE, 'Khop Admin', 'admin', 'en', { password: ADMIN_PASSWORD, email: ADMIN_EMAIL });
  const sita = await user('9800000001', 'Sita Shrestha', 'parent', 'en', { relationship: 'mother' });
  const rita = await user('9800000002', 'Rita Magar', 'parent', 'ne', { relationship: 'mother' });
  const hari = await user('9800000003', 'Hari Prasad Adhikari', 'in_charge');
  const kamala = await user('9800000004', 'Kamala Tamang', 'worker', 'ne');
  const bishnu = await user('9800000008', 'Bishnu Karki', 'worker', 'en', { password: 'temp-2345', mustChangePassword: true });

  const ward5 = await prisma.healthPost.create({
    data: {
      name: 'Ward 5 Health Post', nameNe: 'वडा ५ स्वास्थ्य चौकी', type: 'health_post', ward: 5,
      municipality: 'Tokha Municipality', district: 'Kathmandu', province: 'Bagmati', phone: '014000005',
      address: 'Dhapasi Marg, near the ward office', facilityCode: 'HF-27-05',
      latitude: 27.7539, longitude: 85.3283, vaccinationDays: 'Sun–Fri, 10 AM – 2 PM',
      status: 'approved', approvedAt: new Date(), approvedById: admin.id, createdById: hari.id,
    },
  });
  // More approved posts (no staff) so parents have a list to choose from at registration and in P12.
  const others = [
    { name: 'Ward 4 Health Post', nameNe: 'वडा ४ स्वास्थ्य चौकी', ward: 4, latitude: 27.7461, longitude: 85.3197, phone: '014000004', type: 'health_post' as const, municipality: 'Tokha Municipality', district: 'Kathmandu', address: 'Grande Chowk' },
    { name: 'Urban Health Clinic', nameNe: 'शहरी स्वास्थ्य क्लिनिक', ward: 2, latitude: 27.7402, longitude: 85.3330, phone: '014000002', type: 'urban_clinic' as const, municipality: 'Budhanilkantha Municipality', district: 'Kathmandu', address: 'Chapali Road' },
    { name: 'District Hospital – Immunisation room', nameNe: 'जिल्ला अस्पताल – खोप कक्ष', ward: 1, latitude: 27.7172, longitude: 85.3240, phone: '014000001', type: 'hospital' as const, municipality: 'Kathmandu Metropolitan City', district: 'Kathmandu', address: 'Teku' },
    { name: 'Godawari Primary Health Care Centre', nameNe: 'गोदावरी प्राथमिक स्वास्थ्य केन्द्र', ward: 3, latitude: 27.5960, longitude: 85.3790, phone: '015000003', type: 'phc' as const, municipality: 'Godawari Municipality', district: 'Lalitpur', address: 'Godawari Road' },
  ];
  for (const o of others) {
    await prisma.healthPost.create({
      data: {
        ...o, province: 'Bagmati', vaccinationDays: 'Sun–Fri, 10 AM – 2 PM',
        status: 'approved', approvedAt: new Date(), approvedById: admin.id, createdById: admin.id,
      },
    });
  }
  // A pending registration so the admin approval flow can be shown.
  const pendingIncharge = await user('9800000007', 'Gita Thapa', 'in_charge');
  await prisma.healthPost.create({
    data: {
      name: 'Ward 9 Health Post', type: 'health_post', ward: 9, municipality: 'Tokha Municipality', district: 'Kathmandu',
      province: 'Bagmati', address: 'Jhor Road, Tokha-9', phone: '014000009', facilityCode: 'HF-27-09',
      status: 'pending', createdById: pendingIncharge.id,
      memberships: { create: { userId: pendingIncharge.id, role: 'in_charge', status: 'active' } },
    },
  });

  await prisma.staffMembership.createMany({
    data: [
      { userId: hari.id, healthPostId: ward5.id, role: 'in_charge', status: 'active' },
      { userId: kamala.id, healthPostId: ward5.id, role: 'worker', title: 'fchv', ward: 5, status: 'active', addedById: hari.id },
      { userId: bishnu.id, healthPostId: ward5.id, role: 'worker', title: 'health_worker', status: 'active', addedById: hari.id },
    ],
  });
  await prisma.user.updateMany({ where: { id: { in: [sita.id, rita.id] } }, data: { preferredHealthPostId: ward5.id } });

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
  // Sujal, 3 years: Rita ticked the 6- and 10-week doses from the paper card (dates entered), the rest verified.
  await child({
    name: 'Sujal Magar', sex: 'boy', dob: addMonths(today, -36), guardianPhone: rita.phone, guardianName: rita.name!,
    guardianUserId: rita.id,
    state: (id) => (['OPV1', 'PENTA1', 'PCV1', 'ROTA1', 'FIPV1', 'OPV2', 'PENTA2', 'PCV2', 'ROTA2'].includes(id) ? 'given_by_parent' : 'verified'),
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

  console.log(
    'Seeded: 5 children, 6 health posts (1 pending). Demo password "' + DEMO_PASSWORD + '" for 9800000001-04 and 07; ' +
      '9800000008 temp-2345 (must change); admin ' + (ADMIN_EMAIL ?? ADMIN_PHONE) + ' with ADMIN_PASSWORD.',
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
