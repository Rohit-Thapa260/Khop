import { randomUUID } from 'node:crypto';
import type { FastifyInstance } from 'fastify';
import type { User } from '@prisma/client';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { hmac, randomToken } from '../lib/crypto.js';
import { unauthorized } from '../lib/errors.js';

const hashRefresh = (t: string) => hmac(config.REFRESH_PEPPER, t);

export async function issueTokens(app: FastifyInstance, user: Pick<User, "id" | "role">, familyId: string = randomUUID()) {
  const accessToken = app.jwt.sign({ sub: user.id, role: user.role });
  const refreshToken = randomToken();
  const row = await prisma.refreshToken.create({
    data: {
      userId: user.id,
      tokenHash: hashRefresh(refreshToken),
      familyId,
      expiresAt: new Date(Date.now() + config.refreshTokenTtlDays * 86_400_000),
    },
  });
  return { accessToken, refreshToken, expiresIn: config.accessTokenTtlSec, refreshId: row.id };
}

/**
 * Rotates a refresh token. Reusing an already-rotated token is treated as theft: the whole
 * token family is revoked and the user must log in again.
 */
export async function rotateRefresh(app: FastifyInstance, token: string) {
  const row = await prisma.refreshToken.findUnique({ where: { tokenHash: hashRefresh(token) }, include: { user: true } });
  if (!row) throw unauthorized('Invalid refresh token');
  if (row.revokedAt) {
    await prisma.refreshToken.updateMany({ where: { familyId: row.familyId, revokedAt: null }, data: { revokedAt: new Date() } });
    throw unauthorized('Refresh token reuse detected. Please log in again.');
  }
  if (row.expiresAt < new Date()) throw unauthorized('Refresh token expired');
  const next = await issueTokens(app, row.user, row.familyId);
  await prisma.refreshToken.update({ where: { id: row.id }, data: { revokedAt: new Date(), replacedBy: next.refreshId } });
  return { ...next, user: row.user };
}

/** Revokes a refresh token and returns its owner's id (null if unknown). */
export async function revokeRefresh(token: string): Promise<string | null> {
  const row = await prisma.refreshToken.findUnique({ where: { tokenHash: hashRefresh(token) } });
  if (!row) return null;
  if (!row.revokedAt) await prisma.refreshToken.update({ where: { id: row.id }, data: { revokedAt: new Date() } });
  return row.userId;
}
