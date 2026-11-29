// Runs the daily reminder job immediately (handy for demos): npm run reminders:run
import { prisma } from '../db.js';
import { runReminders } from './reminders.js';

const stats = await runReminders();
console.log('Reminder run finished:', stats);
await prisma.$disconnect();
