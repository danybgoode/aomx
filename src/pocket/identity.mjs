import { createHash } from 'node:crypto';

/** The only stored identity for a pocket player: a hash of the random install id made on the device. */
export const installHash = id => createHash('sha256').update(`aomx-pocket-install:${id}`).digest('hex');
