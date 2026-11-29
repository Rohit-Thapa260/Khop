import { prisma } from '../db.js';
import type { AuthUser } from '../plugins/auth.js';
import { forbidden, notFound } from '../lib/errors.js';

/** The user's approved membership at an approved health post, or null. */
export async function activeMembership(userId: string) {
  return prisma.staffMembership.findFirst({
    where: { userId, status: 'approved', healthPost: { status: 'approved' } },
    include: { healthPost: true },
    orderBy: { createdAt: 'asc' },
  });
}

export async function requireStaff(user: AuthUser) {
  const m = await activeMembership(user.id);
  if (!m) throw forbidden('Only approved health post staff can do this');
  return m;
}

export async function requireInCharge(user: AuthUser, healthPostId?: string) {
  const m = await requireStaff(user);
  if (m.role !== 'incharge' || (healthPostId && m.healthPostId !== healthPostId)) {
    throw forbidden('Only the health post in-charge can do this');
  }
  return m;
}

export type ChildAccess = { kind: 'guardian' } | { kind: 'staff'; healthPostId: string };

/** Parents may see only their own children; staff may see children of their health post. */
export async function childAccess(user: AuthUser, childId: string): Promise<ChildAccess> {
  const child = await prisma.child.findUnique({ where: { id: childId }, select: { id: true, healthPostId: true } });
  if (!child) throw notFound('Child not found');
  const g = await prisma.guardianship.findUnique({ where: { userId_childId: { userId: user.id, childId } } });
  if (g) return { kind: 'guardian' };
  const m = await activeMembership(user.id);
  if (m && child.healthPostId === m.healthPostId) return { kind: 'staff', healthPostId: m.healthPostId };
  // Do not reveal whether the child exists to people without access.
  throw notFound('Child not found');
}

export async function requireStaffForChild(user: AuthUser, childId: string) {
  const a = await childAccess(user, childId);
  if (a.kind !== 'staff') throw forbidden('Only staff of this child\'s health post can do this');
  return a;
}
