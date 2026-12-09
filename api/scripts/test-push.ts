// Sends a real test push (TC17) through the API's notify() -> pushToUser() path.
// Usage: npm run push:test [-- <phone>]   (default: demo parent 9800000001)
// The user must have logged in on a device so its FCM token is registered (POST /devices).
import { prisma } from '../src/db.js';
import { notify } from '../src/services/notify.js';

const phone = process.argv[2] ?? '9800000001';
const user = await prisma.user.findFirst({ where: { phone } });
if (!user) throw new Error(`No user with phone ${phone}`);

const devices = await prisma.device.count({ where: { userId: user.id } });
const link = await prisma.guardianship.findFirst({ where: { userId: user.id }, include: { child: true } });
if (!link) throw new Error(`${phone} has no children`);
const child = link.child;

await notify({
  userId: user.id,
  type: 'reminder_due',
  titleEn: `${child.name}'s vaccines are coming up`,
  titleNe: `${child.name}को खोप आउँदैछ`,
  bodyEn: 'Test push from Khop. Tap to open the schedule.',
  bodyNe: 'खोपबाट परीक्षण सूचना। तालिका हेर्न थिच्नुहोस्।',
  data: { route: `/schedule/${child.id}`, childId: child.id },
});
console.log(`Push sent to ${user.name} (${devices} device(s)), route /schedule/${child.id}`);
await prisma.$disconnect();
