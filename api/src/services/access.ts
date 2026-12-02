import type { HealthPost, StaffMembership } from '@prisma/client';
import { prisma } from '../db.js';
import type { AuthUser } from '../plugins/auth.js';
import { forbidden, HttpError, notFound } from '../lib/errors.js';

export type MembershipWithPost = StaffMembership & { healthPost: HealthPost };

/** The user's health post membership (any status), read fresh from the database. */
export async function membershipOf(userId: string): Promise<MembershipWithPost | null> {
  return prisma.staffMembership.findFirst({
    where: { userId },
    include: { healthPost: true },
    orderBy: { createdAt: 'desc' },
  });
}

/** The user's active membership at an approved health post, or null. */
export async function activeMembership(userId: string) {
  return prisma.staffMembership.findFirst({
    where: { userId, status: 'active', healthPost: { status: 'approved' } },
    include: { healthPost: true },
    orderBy: { createdAt: 'asc' },
  });
}

/**
 * Why a staff account cannot use the health post screens right now, or null if it can.
 * Used by login and by every health post route, so the message is the same everywhere.
 */
export function staffBlock(m: MembershipWithPost | null): HttpError | null {
  if (!m) return new HttpError(403, 'no_health_post', 'This account is not linked to a health post.');
  if (m.status !== 'active') {
    return new HttpError(403, 'membership_disabled', 'Your account at this health post has been deactivated. Contact your in-charge.');
  }
  switch (m.healthPost.status) {
    case 'approved':
      return null;
    case 'pending':
      return new HttpError(403, 'health_post_pending', 'Your health post is waiting for admin approval.');
    case 'rejected':
      return new HttpError(403, 'health_post_rejected', 'Your health post registration was rejected. Edit the details and send it again.');
    case 'suspended':
      return new HttpError(403, 'health_post_suspended', 'This health post has been suspended by the Khop admin. Contact Khop support.');
  }
}

export async function requireStaff(user: AuthUser) {
  if (user.role !== 'in_charge' && user.role !== 'worker') throw forbidden('Only health post staff can do this');
  const m = await membershipOf(user.id);
  const block = staffBlock(m);
  if (block) throw block;
  return m!;
}

export async function requireInCharge(user: AuthUser, healthPostId?: string) {
  const m = await requireStaff(user);
  if (user.role !== 'in_charge' || m.role !== 'in_charge' || (healthPostId && m.healthPostId !== healthPostId)) {
    throw forbidden('Only the health post in-charge can do this');
  }
  return m;
}

export type ChildAccess = { kind: 'guardian' } | { kind: 'staff'; healthPostId: string };

/** Parents may see only their own children; staff may see children of their health post. */
export async function childAccess(user: AuthUser, childId: string): Promise<ChildAccess> {
  const child = await prisma.child.findUnique({ where: { id: childId }, select: { id: true, healthPostId: true } });
  if (!child) throw notFound('Child not found');
  if (user.role === 'parent') {
    const g = await prisma.guardianship.findUnique({ where: { userId_childId: { userId: user.id, childId } } });
    if (g) return { kind: 'guardian' };
  } else if (user.role === 'in_charge' || user.role === 'worker') {
    const m = await activeMembership(user.id);
    if (m && child.healthPostId === m.healthPostId) return { kind: 'staff', healthPostId: m.healthPostId };
  }
  // Do not reveal whether the child exists to people without access.
  throw notFound('Child not found');
}

export async function requireStaffForChild(user: AuthUser, childId: string) {
  await requireStaff(user);
  const a = await childAccess(user, childId);
  if (a.kind !== 'staff') throw forbidden('Only staff of this child\'s health post can do this');
  return a;
}
