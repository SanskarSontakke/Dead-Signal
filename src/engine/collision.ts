export interface AABB {
  id?: string;
  minX: number;
  maxX: number;
  minY: number;
  maxY: number;
  minZ: number;
  maxZ: number;
}

export interface PuddleZone {
  x: number;
  z: number;
  rx: number;
  rz: number;
}

export interface RayHit {
  t: number;
  x: number;
  y: number;
  z: number;
}

export function resolveCircleAABB(
  x: number,
  z: number,
  radius: number,
  yHeight: number,
  boxes: AABB[],
  worldHalf = 68
): { x: number; z: number } {
  let nx = Math.max(-worldHalf + radius, Math.min(worldHalf - radius, x));
  let nz = Math.max(-worldHalf + radius, Math.min(worldHalf - radius, z));

  for (let pass = 0; pass < 2; pass++) {
    for (let i = 0; i < boxes.length; i++) {
      const b = boxes[i];
      if (b.minY > yHeight - 0.1 || b.maxY < 0.25) continue;
      const closestX = Math.max(b.minX, Math.min(nx, b.maxX));
      const closestZ = Math.max(b.minZ, Math.min(nz, b.maxZ));
      const dx = nx - closestX;
      const dz = nz - closestZ;
      const distSq = dx * dx + dz * dz;
      if (distSq < radius * radius) {
        if (distSq > 0.00001) {
          const dist = Math.sqrt(distSq);
          const push = radius - dist;
          nx += (dx / dist) * push;
          nz += (dz / dist) * push;
        } else {
          const dLeft = Math.abs(nx - b.minX);
          const dRight = Math.abs(b.maxX - nx);
          const dFront = Math.abs(nz - b.minZ);
          const dBack = Math.abs(b.maxZ - nz);
          const m = Math.min(dLeft, dRight, dFront, dBack);
          if (m === dLeft) nx = b.minX - radius;
          else if (m === dRight) nx = b.maxX + radius;
          else if (m === dFront) nz = b.minZ - radius;
          else nz = b.maxZ + radius;
        }
      }
    }
  }
  return { x: nx, z: nz };
}

export function raycastAABB(
  ox: number,
  oy: number,
  oz: number,
  dx: number,
  dy: number,
  dz: number,
  maxDist: number,
  box: AABB
): number | null {
  let tmin = 0;
  let tmax = maxDist;

  if (Math.abs(dx) < 1e-6) {
    if (ox < box.minX || ox > box.maxX) return null;
  } else {
    const inv = 1 / dx;
    let t1 = (box.minX - ox) * inv;
    let t2 = (box.maxX - ox) * inv;
    if (t1 > t2) [t1, t2] = [t2, t1];
    tmin = Math.max(tmin, t1);
    tmax = Math.min(tmax, t2);
    if (tmin > tmax) return null;
  }

  if (Math.abs(dy) < 1e-6) {
    if (oy < box.minY || oy > box.maxY) return null;
  } else {
    const inv = 1 / dy;
    let t1 = (box.minY - oy) * inv;
    let t2 = (box.maxY - oy) * inv;
    if (t1 > t2) [t1, t2] = [t2, t1];
    tmin = Math.max(tmin, t1);
    tmax = Math.min(tmax, t2);
    if (tmin > tmax) return null;
  }

  if (Math.abs(dz) < 1e-6) {
    if (oz < box.minZ || oz > box.maxZ) return null;
  } else {
    const inv = 1 / dz;
    let t1 = (box.minZ - oz) * inv;
    let t2 = (box.maxZ - oz) * inv;
    if (t1 > t2) [t1, t2] = [t2, t1];
    tmin = Math.max(tmin, t1);
    tmax = Math.min(tmax, t2);
    if (tmin > tmax) return null;
  }

  return tmin >= 0 && tmin <= maxDist ? tmin : null;
}

export function raycastWorld(
  ox: number,
  oy: number,
  oz: number,
  dx: number,
  dy: number,
  dz: number,
  maxDist: number,
  boxes: AABB[]
): RayHit | null {
  let best = maxDist + 1;
  for (let i = 0; i < boxes.length; i++) {
    const t = raycastAABB(ox, oy, oz, dx, dy, dz, Math.min(maxDist, best), boxes[i]);
    if (t !== null && t < best) {
      best = t;
    }
  }
  if (best <= maxDist) {
    return { t: best, x: ox + dx * best, y: oy + dy * best, z: oz + dz * best };
  }
  return null;
}

export function hasLineOfSight(
  ax: number,
  ay: number,
  az: number,
  bx: number,
  by: number,
  bz: number,
  boxes: AABB[]
): boolean {
  const vx = bx - ax;
  const vy = by - ay;
  const vz = bz - az;
  const dist = Math.hypot(vx, vy, vz);
  if (dist < 0.05) return true;
  const hit = raycastWorld(ax, ay, az, vx / dist, vy / dist, vz / dist, dist - 0.15, boxes);
  return hit === null;
}

export function raycastSphere(
  ox: number,
  oy: number,
  oz: number,
  dx: number,
  dy: number,
  dz: number,
  cx: number,
  cy: number,
  cz: number,
  radius: number,
  maxDist: number
): number | null {
  const fx = ox - cx;
  const fy = oy - cy;
  const fz = oz - cz;
  const b = 2 * (fx * dx + fy * dy + fz * dz);
  const c = fx * fx + fy * fy + fz * fz - radius * radius;
  const disc = b * b - 4 * c;
  if (disc < 0) return null;
  const sq = Math.sqrt(disc);
  const t1 = (-b - sq) * 0.5;
  if (t1 >= 0 && t1 <= maxDist) return t1;
  const t2 = (-b + sq) * 0.5;
  if (t2 >= 0 && t2 <= maxDist) return t2;
  return null;
}
