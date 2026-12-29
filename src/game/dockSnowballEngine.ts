// Full-screen macOS desktop snowball game where falling snow accumulates on top of the Dock.
// An alpine Snowball-Maker vehicle sweeps ALL snow from the Dock edge little by little
// and delivers each tiny load to build towering Snow Giants (Base -> Torso -> Head).

export type TargetStyle = 'bullseye' | 'snowman' | 'pineOrnament';
export type VehicleTask = 'scooping' | 'delivering' | 'depositing';
export type WeatherMode = 'calm' | 'flurry' | 'blizzard';
export type VehicleSkinId = 'alpineRescue' | 'arcticPatrol' | 'forestRanger' | 'midnightStealth';

export interface VehicleSkin {
  id: VehicleSkinId;
  displayName: string;
  bodyColor: string;
  cabColor: string;
  stripeColor: string;
  windshieldColor: string;
  beaconColor: string;
}

export const VEHICLE_SKINS: VehicleSkin[] = [
  {
    id: 'alpineRescue',
    displayName: 'Alpine Rescue',
    bodyColor: '#e05334',
    cabColor: '#d14224',
    stripeColor: 'rgba(255,255,255,0.92)',
    windshieldColor: '#bae6fd',
    beaconColor: '#f59e0b',
  },
  {
    id: 'arcticPatrol',
    displayName: 'Arctic Patrol',
    bodyColor: '#298fdb',
    cabColor: '#1c73bd',
    stripeColor: '#d1f5ff',
    windshieldColor: '#d9f7ff',
    beaconColor: '#38bdf8',
  },
  {
    id: 'forestRanger',
    displayName: 'Forest Ranger',
    bodyColor: '#298f61',
    cabColor: '#1c704a',
    stripeColor: '#fad657',
    windshieldColor: '#ccf2e6',
    beaconColor: '#facc15',
  },
  {
    id: 'midnightStealth',
    displayName: 'Midnight Stealth',
    bodyColor: '#3d475c',
    cabColor: '#293040',
    stripeColor: '#61c2ff',
    windshieldColor: '#8ac7f5',
    beaconColor: '#f5943d',
  },
];

export interface Point {
  x: number;
  y: number;
}

export interface MuzzleFlash {
  x: number;
  y: number;
  angle: number;
  life: number;
  maxLife: number;
}

export interface SnowballProjectile {
  id: number;
  x: number;
  y: number;
  vx: number;
  vy: number;
  bounces: number;
  trail: Point[];
}

export interface DeliveryClod {
  x: number;
  y: number;
  startX: number;
  startY: number;
  targetX: number;
  targetY: number;
  t: number; // 0..1 progress
  duration: number;
  radius: number;
  amount: number;
}

export interface CompletedGiant {
  id: number;
  side: 'left' | 'right';
  slotIndex: number; // 0 = closest to Dock, 1, 2...
  scale: number;
  hatColor: string;
  scarfColor: string;
  hopProgress: number; // 0..1 celebratory entry hop
  swayPhase: number;
}

export interface SnowParticle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  radius: number;
  alpha: number;
  life: number;
  maxLife: number;
  kind: 'snow' | 'accent';
}

export interface FloatingPopup {
  x: number;
  y: number;
  text: string;
  alpha: number;
  life: number;
  maxLife: number;
}

export interface FallingSnowflake {
  x: number;
  y: number;
  vx: number;
  vy: number;
  radius: number;
  opacity: number;
  snowAmount: number;
}

export interface TargetEntity {
  id: number;
  x: number;
  y: number;
  radius: number;
  style: TargetStyle;
  isHit: boolean;
  popScale: number;
  bobPhase: number;
}

export interface DockBounds {
  left: number;
  right: number;
  top: number;
}

export interface SnowGiantRecord {
  id: number;
  number: number;
  name: string;
  completedAt: string; // ISO string
  buildTimeSeconds: number;
  scoopsDelivered: number;
  snowballsThrown: number;
  hitsDuringBuild: number;
  heightMeters: number;
  scale: number;
  hatColor: string;
  scarfColor: string;
  badgeTitle: string;
}

export interface ScreenGameSnapshot {
  score: number;
  throwsCount: number;
  hitsCount: number;
  streak: number;
  bestStreak: number;
  packedSnowballs: number;
  maxSnowballs: number;
  scoopProgress: number;
  giantsBuilt: number;
  giantProgress: number; // 0..1
  giantStageLabel: string;
  currentScoops: number;
  currentHits: number;
  currentBuildSeconds: number;
  dockSnowRemaining: number; // 0..1 relative fullness
  vehicleTask: VehicleTask;
  vehicleSkin: VehicleSkinId;
  vehicleSkinName: string;
  weatherMode: WeatherMode;
  windSpeed: number; // signed px/s gust strength for subtle HUD/debug
  autoDrive: boolean;
  lastEventText: string;
  giantHistory: SnowGiantRecord[];
}

export interface ScreenGameCallbacks {
  onSnapshot: (snap: ScreenGameSnapshot) => void;
  onThrow: () => void;
  onBounce: () => void;
  onSplat: () => void;
  onPack: () => void;
  onDeposit: () => void;
  onGiantComplete: () => void;
  onHit: (streak: number) => void;
}

const HAT_COLORS = ['#1e293b', '#312e81', '#14532d', '#4c1d95', '#7c2d12'];
const SCARF_COLORS = ['#e03d3d', '#2563eb', '#d97706', '#059669', '#db2777'];
const GIANT_NAMES = [
  'Frosty Peak',
  'Drift Baron',
  'Powder Gus',
  'Glacier Mae',
  'Summit Otto',
  'Flurry Kit',
  'Alpine Pip',
  'Timber Flake',
  'Crystal Ben',
  'Bramble Ice',
];
const STORAGE_KEY = 'snowball_giant_gallery_v1';
const SKIN_STORAGE_KEY = 'snowball_vehicle_skin_v1';

export class DockSnowballEngine {
  static readonly gravity = 640;
  static readonly snowballRadius = 9.5;
  static readonly maxLaunchSpeed = 1120;
  static readonly slingshotPowerScale = 4.9;
  static readonly bounceRestitution = 0.44;
  static readonly bounceFriction = 0.68;
  static readonly maxPackedSnowballs = 6;
  static readonly driftBinsCount = 36;
  static readonly maxDriftHeight = 22;
  static readonly vehicleWidth = 88;
  static readonly vehicleSpeed = 175;

  private width = 1440;
  private height = 900;
  private menuBarHeight = 28;
  private dockBounds: DockBounds = { left: 460, right: 980, top: 822 };

  // Accumulated snow height per bin along the top edge of the Dock
  private driftBins: number[] = [];

  // Dynamic snowfall & blizzard weather state
  private weatherMode: WeatherMode = 'calm';
  private windPhase = 0;
  private currentWind = 0; // px/s horizontal push
  private windRibbons: { x: number; y: number; len: number; speed: number; alpha: number }[] = [];

  // Vehicle state riding along top of Dock
  private vehicleX = 720;
  private vehicleVx = 0;
  private vehicleFacing: 1 | -1 = 1;
  private wheelAngle = 0;
  private vehicleTask: VehicleTask = 'scooping';
  private vehicleSkin: VehicleSkinId = 'alpineRescue';
  private carrySnow = 0; // 0..1 small load of snow carried in front scoop
  private depositCooldown = 0;
  private scoopProgress = 0.35; // secondary ammo press toward throwable snowball
  private packedSnowballs = 3;
  private maxSnowballs = DockSnowballEngine.maxPackedSnowballs;
  private autoDrive = true;
  private moveInput = 0;

  // Incremental Snow Giant builder state (right on top of the Dock center/edge!)
  private giantProgress = 0.14; // starts with a cute little starter snow mound
  private giantsBuilt = 0;
  private giantVisualScale = 1.0;
  private activeGiantPulse = 0;
  private currentBuildSeconds = 0;
  private currentScoops = 0;
  private currentThrows = 0;
  private currentHits = 0;
  private giantHistory: SnowGiantRecord[] = [];
  private completedGiants: CompletedGiant[] = [];
  private deliveryClods: DeliveryClod[] = [];

  // Aim & launch state
  private isDragging = false;
  private dragStart: Point = { x: 0, y: 0 };
  private dragCurrent: Point = { x: 0, y: 0 };
  private hoverPoint: Point | null = null;
  private keyboardAimAngle = Math.PI / 3.3;
  private keyboardPower = 720;
  private showKeyboardPreview = false;

  // Entities
  private static readonly turretBarrelLength = 22;
  private nextId = 1;
  private projectiles: SnowballProjectile[] = [];
  private targets: TargetEntity[] = [];
  private particles: SnowParticle[] = [];
  private muzzleFlashes: MuzzleFlash[] = [];
  private popups: FloatingPopup[] = [];
  private flakes: FallingSnowflake[] = [];
  private turretRecoil = 0;
  private vehicleBounce = 0;
  private lastAimAngle: number | null = null;

  // Scores
  private score = 0;
  private throwsCount = 0;
  private hitsCount = 0;
  private streak = 0;
  private bestStreak = 0;
  private lastEventText = 'Vehicle sweeps every flake on the Dock to build Snow Giants little by little';
  private snapshotTimer = 0;

  private callbacks: ScreenGameCallbacks;

  constructor(callbacks: ScreenGameCallbacks) {
    this.callbacks = callbacks;
    this.loadHistory();
    this.resetDrifts(true);
    this.seedFlakes(62);
    this.seedWindRibbons();
    this.spawnInitialTargets();
    this.emitSnapshot();
  }

  private seedWindRibbons() {
    this.windRibbons = Array.from({ length: 14 }, () => ({
      x: Math.random() * this.width,
      y: this.menuBarHeight + Math.random() * Math.max(200, this.height - this.menuBarHeight),
      len: 120 + Math.random() * 190,
      speed: 520 + Math.random() * 440,
      alpha: 0.08 + Math.random() * 0.14,
    }));
  }

  setWeatherMode(mode: WeatherMode) {
    this.weatherMode = mode;
    if (mode === 'calm') {
      this.lastEventText = 'Calm snowfall across the desktop';
    } else if (mode === 'flurry') {
      this.lastEventText = 'Brisk flurry building — extra snow drifting onto the Dock';
      this.seedFlakes(28);
    } else {
      this.lastEventText = 'Blizzard sweeping across the screen! Wind curves snowballs';
      this.seedFlakes(72);
    }
    this.emitSnapshot();
  }

  cycleWeatherMode(): WeatherMode {
    const order: WeatherMode[] = ['calm', 'flurry', 'blizzard'];
    const next = order[(order.indexOf(this.weatherMode) + 1) % order.length];
    this.setWeatherMode(next);
    return next;
  }

  toggleBlizzard(): WeatherMode {
    const next: WeatherMode = this.weatherMode === 'blizzard' ? 'calm' : 'blizzard';
    this.setWeatherMode(next);
    return next;
  }

  get activeVehicleSkin(): VehicleSkin {
    return VEHICLE_SKINS.find((s) => s.id === this.vehicleSkin) ?? VEHICLE_SKINS[0];
  }

  setVehicleSkin(skinId: VehicleSkinId) {
    this.vehicleSkin = skinId;
    try {
      if (typeof window !== 'undefined') {
        window.localStorage.setItem(SKIN_STORAGE_KEY, skinId);
      }
    } catch {
      // Ignore storage errors
    }
    this.lastEventText = `Vehicle skin: ${this.activeVehicleSkin.displayName}`;
    this.emitSnapshot();
  }

  cycleVehicleSkin(): VehicleSkinId {
    const idx = VEHICLE_SKINS.findIndex((s) => s.id === this.vehicleSkin);
    const next = VEHICLE_SKINS[(idx + 1) % VEHICLE_SKINS.length];
    this.setVehicleSkin(next.id);
    return next.id;
  }

  private loadHistory() {
    try {
      const savedSkin = typeof window !== 'undefined' ? window.localStorage.getItem(SKIN_STORAGE_KEY) : null;
      if (savedSkin && VEHICLE_SKINS.some((s) => s.id === savedSkin)) {
        this.vehicleSkin = savedSkin as VehicleSkinId;
      }
      const raw = typeof window !== 'undefined' ? window.localStorage.getItem(STORAGE_KEY) : null;
      if (!raw) return;
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) {
        this.giantHistory = parsed;
        this.giantsBuilt = parsed.length;
        // Restore up to 6 most recent flanking giants onto the desktop visually
        const recent = parsed.slice(-6);
        this.completedGiants = recent.map((rec, idx) => ({
          id: rec.id,
          side: idx % 2 === 0 ? 'left' : 'right',
          slotIndex: Math.floor(idx / 2) % 3,
          scale: rec.scale,
          hatColor: rec.hatColor,
          scarfColor: rec.scarfColor,
          hopProgress: 1,
          swayPhase: idx * 1.1,
        }));
      }
    } catch {
      // Ignore storage access errors
    }
  }

  private saveHistory() {
    try {
      if (typeof window !== 'undefined') {
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(this.giantHistory));
      }
    } catch {
      // Ignore storage quota errors
    }
  }

  clearGallery() {
    this.giantHistory = [];
    this.completedGiants = [];
    this.giantsBuilt = 0;
    try {
      if (typeof window !== 'undefined') {
        window.localStorage.removeItem(STORAGE_KEY);
      }
    } catch {
      // Ignore storage errors
    }
    this.lastEventText = 'Snow Giant gallery cleared · Building fresh Giant #1';
    this.emitSnapshot();
  }

  setLayout(width: number, height: number, menuBarHeight: number, dockBounds: DockBounds) {
    const prevDockWidth = this.dockBounds.right - this.dockBounds.left;
    this.width = Math.max(320, width);
    this.height = Math.max(240, height);
    this.menuBarHeight = menuBarHeight;
    this.dockBounds = dockBounds;

    const minX = this.vehicleMinX;
    const maxX = this.vehicleMaxX;
    if (prevDockWidth <= 10) {
      this.vehicleX = (minX + maxX) / 2;
    } else {
      this.vehicleX = Math.min(Math.max(this.vehicleX, minX), maxX);
    }

    for (const t of this.targets) {
      t.x = Math.min(Math.max(t.x, 60), this.width - 60);
      t.y = Math.min(Math.max(t.y, this.menuBarHeight + 60), this.dockBounds.top - 120);
    }
  }

  get vehicleMinX(): number {
    return this.dockBounds.left + DockSnowballEngine.vehicleWidth / 2 - 4;
  }

  get vehicleMaxX(): number {
    return Math.max(
      this.vehicleMinX,
      this.dockBounds.right - DockSnowballEngine.vehicleWidth / 2 + 4
    );
  }

  /// Build pad on the right side of the measured Dock top edge where the Snow Giant grows little by little
  get giantBuildX(): number {
    return Math.max(this.dockBounds.left + 90, this.dockBounds.right - 36);
  }

  get turretPivot(): Point {
    return {
      x: this.vehicleX + this.vehicleFacing * 10,
      y: this.dockBounds.top - 37 + this.vehicleBounce * 3,
    };
  }

  get effectiveAimAngle(): number {
    const vel = this.currentAimVelocity();
    if (vel && Math.hypot(vel.x, vel.y) > 1) {
      return Math.atan2(vel.y, vel.x);
    }
    return this.lastAimAngle ?? (this.vehicleFacing >= 0 ? -0.58 : -Math.PI + 0.58);
  }

  private getMuzzlePoint(angle: number, recoil: number): Point {
    const pivot = this.turretPivot;
    const reach = DockSnowballEngine.turretBarrelLength - recoil * 7;
    return {
      x: pivot.x + Math.cos(angle) * reach,
      y: pivot.y + Math.sin(angle) * reach,
    };
  }

  get launcherOrigin(): Point {
    return this.getMuzzlePoint(this.effectiveAimAngle, this.turretRecoil);
  }

  get giantStageLabel(): string {
    if (this.giantProgress < 0.42) return 'Base';
    if (this.giantProgress < 0.74) return 'Torso';
    return 'Head';
  }

  get dockSnowRemaining(): number {
    const total = this.driftBins.reduce((sum, h) => sum + h, 0);
    const maxPossible = this.driftBins.length * DockSnowballEngine.maxDriftHeight;
    return maxPossible > 0 ? Math.min(1, total / (maxPossible * 0.55)) : 0;
  }

  setMoveInput(dir: number) {
    this.moveInput = Math.sign(dir);
  }

  setAutoDrive(enabled: boolean) {
    this.autoDrive = enabled;
    this.lastEventText = enabled
      ? 'Auto-scoop enabled · Vehicle gathers all snow to grow Snow Giants'
      : 'Manual drive · Use ←/→ or A/D to scoop and deliver snow';
    this.emitSnapshot();
  }

  dropSnowBurst() {
    const dockW = Math.max(120, this.dockBounds.right - this.dockBounds.left);
    for (let i = 0; i < 54; i++) {
      this.flakes.push({
        x: this.dockBounds.left + Math.random() * dockW,
        y: this.menuBarHeight + Math.random() * 140,
        vx: -16 + Math.random() * 32,
        vy: 74 + Math.random() * 68,
        radius: 2 + Math.random() * 2.5,
        opacity: 0.7 + Math.random() * 0.25,
        snowAmount: 3.0,
      });
    }
    this.lastEventText = 'Fresh snowfall dropping onto the Dock!';
    this.emitSnapshot();
  }

  resetGame() {
    this.score = 0;
    this.throwsCount = 0;
    this.hitsCount = 0;
    this.streak = 0;
    this.bestStreak = 0;
    this.projectiles = [];
    this.deliveryClods = [];
    this.particles = [];
    this.muzzleFlashes = [];
    this.popups = [];
    this.turretRecoil = 0;
    this.vehicleBounce = 0;
    this.lastAimAngle = null;
    this.giantProgress = 0.14;
    this.currentBuildSeconds = 0;
    this.currentScoops = 0;
    this.currentThrows = 0;
    this.currentHits = 0;
    this.packedSnowballs = 3;
    this.scoopProgress = 0.35;
    this.carrySnow = 0;
    this.vehicleTask = 'scooping';
    this.resetDrifts(true);
    this.spawnInitialTargets();
    this.vehicleX = (this.vehicleMinX + this.vehicleMaxX) / 2;
    this.lastEventText = `Fresh snow laid on the Dock · Building Snow Giant #${this.giantsBuilt + 1}`;
    this.emitSnapshot();
  }

  // MARK: - Pointer Aim & Launch

  updateHover(point: Point | null) {
    this.hoverPoint = point;
  }

  beginDrag(point: Point) {
    this.showKeyboardPreview = false;
    this.isDragging = true;
    this.dragStart = { ...point };
    this.dragCurrent = { ...point };
  }

  updateDrag(point: Point) {
    if (!this.isDragging) return;
    this.dragCurrent = { ...point };
  }

  endDrag(point: Point) {
    if (!this.isDragging) return;
    this.dragCurrent = { ...point };
    this.isDragging = false;

    const dx = this.dragStart.x - this.dragCurrent.x;
    const dy = this.dragStart.y - this.dragCurrent.y;
    const dist = Math.hypot(dx, dy);

    if (dist < 10) {
      const vel = this.ballisticVelocity(this.turretPivot, point);
      this.launchSnowball(vel);
    } else {
      const vel = this.clampedVelocity(
        dx * DockSnowballEngine.slingshotPowerScale,
        dy * DockSnowballEngine.slingshotPowerScale
      );
      this.launchSnowball(vel);
    }
  }

  cancelDrag() {
    this.isDragging = false;
  }

  adjustAimAngle(delta: number) {
    this.keyboardAimAngle = Math.min(Math.max(this.keyboardAimAngle + delta, 0.2), Math.PI - 0.2);
    this.showKeyboardPreview = true;
  }

  throwFromKeyboard() {
    const vx = Math.cos(this.keyboardAimAngle) * this.keyboardPower;
    const vy = -Math.sin(this.keyboardAimAngle) * this.keyboardPower;
    this.showKeyboardPreview = false;
    this.launchSnowball({ x: vx, y: vy });
  }

  launchSnowball(vel: Point) {
    if (this.packedSnowballs <= 0) {
      this.lastEventText = 'Hopper empty — scooping more snow on the Dock!';
      this.autoDrive = true;
      this.emitSnapshot();
      return;
    }

    this.packedSnowballs -= 1;
    const clamped = this.clampedVelocity(vel.x, vel.y);
    if (Math.abs(clamped.x) > 15) {
      this.vehicleFacing = clamped.x >= 0 ? 1 : -1;
    }
    const aim = Math.atan2(clamped.y, clamped.x);
    this.lastAimAngle = aim;
    const muzzle = this.getMuzzlePoint(aim, 0);
    this.turretRecoil = 1;
    this.vehicleBounce = 1;

    this.projectiles.push({
      id: this.nextId++,
      x: muzzle.x,
      y: muzzle.y,
      vx: clamped.x,
      vy: clamped.y,
      bounces: 0,
      trail: [{ ...muzzle }],
    });
    this.throwsCount += 1;
    this.currentThrows += 1;
    this.muzzleFlashes.push({
      x: muzzle.x,
      y: muzzle.y,
      angle: aim,
      life: 0,
      maxLife: 0.26,
    });
    this.spawnMuzzleBlast(muzzle, aim);
    this.callbacks.onThrow();
    this.emitSnapshot();
  }

  // MARK: - Simulation Loop

  step(dt: number) {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    this.activeGiantPulse = Math.max(0, this.activeGiantPulse - safeDt * 3.5);
    this.turretRecoil = Math.max(0, this.turretRecoil - safeDt * 5.2);
    this.vehicleBounce = Math.max(0, this.vehicleBounce - safeDt * 6.0);
    this.currentBuildSeconds += safeDt;

    this.updateWeather(safeDt);
    this.updateFallingSnow(safeDt);
    this.updateVehicle(safeDt);
    this.updateDeliveryClods(safeDt);
    this.updateCompletedGiants(safeDt);
    this.updateProjectiles(safeDt);
    this.updateTargets(safeDt);
    this.updateParticles(safeDt);
    this.updateMuzzleFlashes(safeDt);
    this.updatePopups(safeDt);

    const targetFlakeCount =
      this.weatherMode === 'blizzard' ? 175 : this.weatherMode === 'flurry' ? 105 : 56;
    const spawnRate =
      this.weatherMode === 'blizzard' ? 95 : this.weatherMode === 'flurry' ? 46 : 20;
    if (this.flakes.length < targetFlakeCount && Math.random() < safeDt * spawnRate) {
      this.seedFlakes(this.weatherMode === 'blizzard' ? 3 : 1);
    }

    this.snapshotTimer += safeDt;
    if (this.snapshotTimer >= 0.08) {
      this.snapshotTimer = 0;
      this.emitSnapshot();
    }
  }

  private updateWeather(dt: number) {
    this.windPhase += dt * (this.weatherMode === 'blizzard' ? 2.1 : 1.0);
    const gustWave = Math.sin(this.windPhase) * 0.65 + Math.sin(this.windPhase * 2.3 + 1.1) * 0.35;
    const targetWind =
      this.weatherMode === 'blizzard'
        ? 290 + gustWave * 115
        : this.weatherMode === 'flurry'
        ? 105 + gustWave * 45
        : gustWave * 14;
    this.currentWind += (targetWind - this.currentWind) * Math.min(1, dt * 3.2);

    // Move translucent wind ribbons during flurry/blizzard
    if (this.weatherMode !== 'calm') {
      const speedMult = this.weatherMode === 'blizzard' ? 1.0 : 0.45;
      for (const r of this.windRibbons) {
        r.x += r.speed * speedMult * dt;
        r.y += 65 * speedMult * dt;
        if (r.x > this.width + r.len) {
          r.x = -r.len - Math.random() * 140;
          r.y = this.menuBarHeight + Math.random() * Math.max(180, this.height - this.menuBarHeight);
        }
        if (r.y > this.height + 20) {
          r.y = this.menuBarHeight + Math.random() * 120;
        }
      }
    }
  }

  private resetDrifts(seeded: boolean) {
    const count = DockSnowballEngine.driftBinsCount;
    this.driftBins = Array.from({ length: count }, (_, i) => {
      if (!seeded) return 0;
      if (i > count - 4) return 3;
      const wave = Math.sin((i / count) * Math.PI * 2.8) * 3.8;
      return Math.max(5.5, Math.min(16.5, 11 + wave));
    });
  }

  private seedFlakes(count: number) {
    for (let i = 0; i < count; i++) {
      const overDock = Math.random() < 0.72;
      const dockW = Math.max(120, this.dockBounds.right - this.dockBounds.left);
      const x = overDock
        ? this.dockBounds.left + Math.random() * dockW
        : Math.random() * this.width;
      const y = count > 5 ? Math.random() * this.dockBounds.top : this.menuBarHeight - 8;
      this.flakes.push({
        x,
        y,
        vx: -12 + Math.random() * 24,
        vy: 38 + Math.random() * 48,
        radius: 1.5 + Math.random() * 2.5,
        opacity: 0.35 + Math.random() * 0.5,
        snowAmount: 1.85,
      });
    }
  }

  private updateFallingSnow(dt: number) {
    const next: FallingSnowflake[] = [];
    const dockW = Math.max(1, this.dockBounds.right - this.dockBounds.left);
    const speedBoost = this.weatherMode === 'blizzard' ? 1.85 : this.weatherMode === 'flurry' ? 1.28 : 1.0;

    for (const f of this.flakes) {
      const windPush = this.currentWind * (0.7 + f.radius * 0.14);
      f.x += (f.vx + windPush + Math.sin(f.y * 0.025) * 8) * dt;
      f.y += f.vy * speedBoost * dt;

      if (f.x >= this.dockBounds.left && f.x <= this.dockBounds.right) {
        const binIndex = Math.min(
          DockSnowballEngine.driftBinsCount - 1,
          Math.max(0, Math.floor(((f.x - this.dockBounds.left) / dockW) * DockSnowballEngine.driftBinsCount))
        );
        const surfaceY = this.dockBounds.top - this.driftBins[binIndex];
        if (f.y >= surfaceY) {
          const amountBoost = this.weatherMode === 'blizzard' ? 1.2 : 1.0;
          this.addSnowAtX(f.x, f.snowAmount * amountBoost);
          continue;
        }
      }

      if (f.y > this.height + 10) continue;
      if (f.x < -16) f.x = this.width + 10;
      if (f.x > this.width + 16) f.x = -10;
      next.push(f);
    }

    this.flakes = next;
  }

  private addSnowAtX(x: number, amount: number) {
    const dockW = Math.max(1, this.dockBounds.right - this.dockBounds.left);
    const centerBin = Math.floor(((x - this.dockBounds.left) / dockW) * DockSnowballEngine.driftBinsCount);
    const weights = [0.45, 1.0, 0.45];
    for (let offset = -1; offset <= 1; offset++) {
      const idx = centerBin + offset;
      if (idx >= 0 && idx < DockSnowballEngine.driftBinsCount) {
        this.driftBins[idx] = Math.min(
          DockSnowballEngine.maxDriftHeight,
          this.driftBins[idx] + amount * weights[offset + 1]
        );
      }
    }
  }

  private updateVehicle(dt: number) {
    const minX = this.vehicleMinX;
    const maxX = Math.max(minX, this.giantBuildX - 68); // park right beside the Snow Giant
    const dropOffX = maxX;
    let targetDir = this.moveInput;

    // Manual override immediately lets player steer & scoop
    if (targetDir !== 0) {
      this.vehicleTask = 'scooping';
      const desiredVx = targetDir * DockSnowballEngine.vehicleSpeed;
      this.vehicleVx += (desiredVx - this.vehicleVx) * Math.min(1, dt * 9);
      this.vehicleX = Math.min(Math.max(this.vehicleX + this.vehicleVx * dt, minX), dropOffX);
      this.vehicleFacing = targetDir > 0 ? 1 : -1;
      this.wheelAngle += (this.vehicleVx * dt) / 8;

      const plowX = this.vehicleX + this.vehicleFacing * (DockSnowballEngine.vehicleWidth / 2 - 2);
      const scooped = this.scoopSnowAt(plowX, dt);
      if (scooped > 0) this.handleScoopedSnow(plowX, scooped);

      // Deliver automatically when player drives up close to the giant with snow
      if (this.carrySnow > 0.12 && this.vehicleX >= dropOffX - 18) {
        this.tossLittleSnowToGiant();
      }
      return;
    }

    if (!this.autoDrive) {
      this.vehicleVx *= 0.85;
      return;
    }

    // Autonomous scoop-all -> deliver -> deposit little-by-little loop!
    if (this.vehicleTask === 'depositing') {
      this.vehicleVx *= 0.8;
      this.vehicleFacing = 1;
      this.depositCooldown -= dt;
      if (this.depositCooldown <= 0) {
        this.vehicleTask = 'scooping';
      }
      return;
    }

    // Full end-to-end Dock sweep while auto-scoop is enabled:
    // 'scooping' drives all the way to the left edge, 'delivering' sweeps all the way back to the giant.
    if (this.vehicleTask === 'scooping') {
      const diff = minX - this.vehicleX;
      if (Math.abs(diff) <= 6) {
        this.vehicleTask = 'delivering';
        targetDir = 1;
      } else {
        targetDir = -1;
      }
    }

    if (this.vehicleTask === 'delivering') {
      const diff = dropOffX - this.vehicleX;
      if (Math.abs(diff) <= 6) {
        if (this.carrySnow > 0.01) {
          this.tossLittleSnowToGiant();
        }
        this.vehicleTask = 'depositing';
        this.depositCooldown = 0.28;
        targetDir = 0;
      } else {
        targetDir = 1;
      }
    }

    const desiredVx = targetDir * DockSnowballEngine.vehicleSpeed;
    this.vehicleVx += (desiredVx - this.vehicleVx) * Math.min(1, dt * 8.5);
    this.vehicleX = Math.min(Math.max(this.vehicleX + this.vehicleVx * dt, minX), dropOffX);

    if (Math.abs(this.vehicleVx) > 8) {
      this.vehicleFacing = this.vehicleVx >= 0 ? 1 : -1;
      this.wheelAngle += (this.vehicleVx * dt) / 8;
    }

    // Scoop snow wherever the plow passes so not a single flake is wasted
    const plowX = this.vehicleX + this.vehicleFacing * (DockSnowballEngine.vehicleWidth / 2 - 2);
    const scooped = this.scoopSnowAt(plowX, dt);
    if (scooped > 0) {
      this.handleScoopedSnow(plowX, scooped);
    }
  }

  private handleScoopedSnow(plowX: number, scooped: number) {
    // Little white snow spray flying off the plow blade
    if (Math.random() < 0.72) {
      this.particles.push({
        x: plowX,
        y: this.dockBounds.top - 6,
        vx: this.vehicleFacing * (18 + Math.random() * 44),
        vy: -36 - Math.random() * 48,
        radius: 1.8 + Math.random() * 2.1,
        alpha: 0.92,
        life: 0,
        maxLife: 0.34,
        kind: 'snow',
      });
    }

    // Fill the scoop's carry load along the full end-to-end sweep
    this.carrySnow = Math.min(1.0, this.carrySnow + scooped * 0.025);

    // Also slowly pack throwable snowballs in the hopper
    if (this.packedSnowballs < this.maxSnowballs) {
      this.scoopProgress += scooped * 0.024;
      if (this.scoopProgress >= 1) {
        this.scoopProgress -= 1;
        this.packedSnowballs += 1;
        this.callbacks.onPack();
      }
    }
  }

  private tossLittleSnowToGiant() {
    if (this.carrySnow <= 0.01) return;
    const amount = Math.min(this.carrySnow, 0.85);
    this.carrySnow = Math.max(0, this.carrySnow - amount);

    // Each end-to-end sweep visibly grows the Snow Giant!
    const progressIncrement = 0.055 + amount * 0.085;
    const tip = this.getActiveGiantDepositPoint();
    const startX = this.vehicleX + 34;
    const startY = this.dockBounds.top - 16;

    this.deliveryClods.push({
      x: startX,
      y: startY,
      startX,
      startY,
      targetX: tip.x,
      targetY: tip.y,
      t: 0,
      duration: 0.34,
      radius: 4.5 + amount * 4.5,
      amount: progressIncrement,
    });
  }

  private getActiveGiantDepositPoint(): Point {
    const x = this.giantBuildX;
    const baseY = this.dockBounds.top;
    if (this.giantProgress < 0.42) {
      const p = this.giantProgress / 0.42;
      return { x, y: baseY - (8 + p * 34) };
    }
    if (this.giantProgress < 0.74) {
      const p = (this.giantProgress - 0.42) / 0.32;
      return { x, y: baseY - (48 + p * 30) };
    }
    const p = (this.giantProgress - 0.74) / 0.26;
    return { x, y: baseY - (82 + p * 22) };
  }

  private updateDeliveryClods(dt: number) {
    const surviving: DeliveryClod[] = [];
    for (const c of this.deliveryClods) {
      c.t += dt / c.duration;
      if (c.t >= 1) {
        this.applySnowToGiant(c.targetX, c.targetY, c.amount);
        continue;
      }
      const arcLift = Math.sin(c.t * Math.PI) * 34;
      c.x = c.startX + (c.targetX - c.startX) * c.t;
      c.y = c.startY + (c.targetY - c.startY) * c.t - arcLift;
      surviving.push(c);
    }
    this.deliveryClods = surviving;
  }

  private applySnowToGiant(x: number, y: number, amount: number) {
    this.giantProgress += amount;
    this.currentScoops += 1;
    this.activeGiantPulse = 1.0;
    this.spawnSplat({ x, y }, 8, false);
    this.callbacks.onDeposit();

    const pct = Math.min(100, Math.round(this.giantProgress * 100));
    if (this.giantProgress >= 1.0) {
      this.completeCurrentGiant();
    } else {
      this.popups.push({
        x,
        y: y - 14,
        text: `+snow · ${pct}%`,
        alpha: 0.95,
        life: 0,
        maxLife: 0.65,
      });
      this.lastEventText = `Building Snow Giant #${this.giantsBuilt + 1} (${this.giantStageLabel} · ${pct}%)`;
      this.emitSnapshot();
    }
  }

  private assignSignatureBadge(
    number: number,
    buildSeconds: number,
    scoops: number,
    hits: number,
    scale: number
  ): string {
    if (number === 1) return 'First Giant';
    if (buildSeconds <= 28) return 'Speed Builder';
    if (hits >= 3) return 'Sharp Shooter';
    if (scale >= 1.14) return 'Colossus';
    if (scoops >= 14) return 'Snow Sweeper';
    if (number % 5 === 0) return 'Milestone';
    return 'Winter Artisan';
  }

  private completeCurrentGiant() {
    this.giantProgress = 0.04;
    const count = this.giantsBuilt;
    const number = count + 1;
    this.giantsBuilt = number;

    const side: 'left' | 'right' = count % 2 === 0 ? 'left' : 'right';
    const slotIndex = Math.floor(count / 2) % 3;
    const scale = Number((0.9 + (count % 3) * 0.14).toFixed(2));
    const heightMeters = Number((1.75 + scale * 0.55 + Math.min(this.currentScoops, 20) * 0.02).toFixed(1));
    const hatColor = HAT_COLORS[count % HAT_COLORS.length];
    const scarfColor = SCARF_COLORS[count % SCARF_COLORS.length];
    const buildTimeSeconds = Math.max(1, Math.round(this.currentBuildSeconds));
    const badgeTitle = this.assignSignatureBadge(number, buildTimeSeconds, this.currentScoops, this.currentHits, scale);

    const record: SnowGiantRecord = {
      id: Date.now() + Math.floor(Math.random() * 1000),
      number,
      name: `${GIANT_NAMES[count % GIANT_NAMES.length]} #${number}`,
      completedAt: new Date().toISOString(),
      buildTimeSeconds,
      scoopsDelivered: this.currentScoops,
      snowballsThrown: this.currentThrows,
      hitsDuringBuild: this.currentHits,
      heightMeters,
      scale,
      hatColor,
      scarfColor,
      badgeTitle,
    };

    this.giantHistory = [...this.giantHistory, record];
    this.saveHistory();

    this.currentBuildSeconds = 0;
    this.currentScoops = 0;
    this.currentThrows = 0;
    this.currentHits = 0;

    this.completedGiants.push({
      id: record.id,
      side,
      slotIndex,
      scale,
      hatColor,
      scarfColor,
      hopProgress: 0,
      swayPhase: Math.random() * Math.PI * 2,
    });
    if (this.completedGiants.length > 6) {
      this.completedGiants.shift();
    }

    this.spawnSplat({ x: this.giantBuildX, y: this.dockBounds.top - 72 }, 30, true);
    this.popups.push({
      x: this.giantBuildX,
      y: this.dockBounds.top - 122,
      text: `Snow Giant #${this.giantsBuilt}!`,
      alpha: 1,
      life: 0,
      maxLife: 1.2,
    });
    this.callbacks.onGiantComplete();
    this.lastEventText = `Snow Giant #${this.giantsBuilt} complete! Gathering snow for the next one`;
    this.emitSnapshot();
  }

  private updateCompletedGiants(dt: number) {
    for (const g of this.completedGiants) {
      g.swayPhase += dt * 1.4;
      if (g.hopProgress < 1) {
        g.hopProgress = Math.min(1, g.hopProgress + dt * 2.4);
      }
    }
  }

  private scoopSnowAt(plowX: number, dt: number): number {
    const dockW = Math.max(1, this.dockBounds.right - this.dockBounds.left);
    const centerBin = Math.floor(((plowX - this.dockBounds.left) / dockW) * this.driftBins.length);
    const takeRate = 18 * dt;
    let totalTaken = 0;

    for (let offset = -1; offset <= 1; offset++) {
      const idx = centerBin + offset;
      if (idx >= 0 && idx < this.driftBins.length && this.driftBins[idx] > 0.08) {
        const take = Math.min(this.driftBins[idx], takeRate * (offset === 0 ? 1 : 0.65));
        this.driftBins[idx] -= take;
        if (this.driftBins[idx] < 0.12) {
          totalTaken += this.driftBins[idx];
          this.driftBins[idx] = 0;
        } else {
          totalTaken += take;
        }
      }
    }
    return totalTaken;
  }

  private updateProjectiles(dt: number) {
    const r = DockSnowballEngine.snowballRadius;
    const surviving: SnowballProjectile[] = [];

    for (const p of this.projectiles) {
      // Subtle real crosswind pushes airborne snowballs during Flurry/Blizzard!
      const windAccel = this.currentWind * 0.72;
      p.vx += windAccel * dt;
      p.vy += DockSnowballEngine.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;

      if (p.trail.length > 24) p.trail.shift();
      p.trail.push({ x: p.x, y: p.y });

      let hit = false;
      for (const t of this.targets) {
        if (t.isHit) continue;
        if (Math.hypot(p.x - t.x, p.y - t.y) <= r + t.radius) {
          this.handleTargetHit(t);
          hit = true;
          break;
        }
      }
      if (hit) continue;

      if (p.x >= this.width - r) {
        p.x = this.width - r;
        p.vx = -Math.abs(p.vx) * 0.55;
        this.spawnSplat({ x: p.x, y: p.y }, 6, false);
        this.callbacks.onBounce();
      } else if (p.x <= r) {
        p.x = r;
        p.vx = Math.abs(p.vx) * 0.55;
        this.spawnSplat({ x: p.x, y: p.y }, 6, false);
        this.callbacks.onBounce();
      }

      const overDock = p.x >= this.dockBounds.left - 4 && p.x <= this.dockBounds.right + 4;
      const floorY = overDock ? this.dockBounds.top - r : this.height - r;

      if (p.y >= floorY) {
        p.y = floorY;
        if (overDock && p.bounces < 1 && Math.abs(p.vy) > 150) {
          p.bounces += 1;
          p.vy = -Math.abs(p.vy) * DockSnowballEngine.bounceRestitution;
          p.vx *= DockSnowballEngine.bounceFriction;
          this.spawnSplat({ x: p.x, y: this.dockBounds.top }, 8, false);
          this.callbacks.onBounce();
          surviving.push(p);
        } else {
          this.spawnSplat({ x: p.x, y: floorY + r }, 14, false);
          if (overDock) {
            this.addSnowAtX(p.x, 4.5);
          }
          this.streak = 0;
          this.callbacks.onSplat();
          this.emitSnapshot();
        }
        continue;
      }

      surviving.push(p);
    }

    this.projectiles = surviving;
  }

  private handleTargetHit(t: TargetEntity) {
    t.isHit = true;
    this.score += 1;
    this.hitsCount += 1;
    this.currentHits += 1;
    this.streak += 1;
    this.bestStreak = Math.max(this.bestStreak, this.streak);
    this.spawnSplat({ x: t.x, y: t.y }, 24, true);

    // Reward target hits with bonus snow dropping onto the measured Dock for the Snow Giant!
    const dockW = Math.max(120, this.dockBounds.right - this.dockBounds.left);
    for (let i = 0; i < 6; i++) {
      this.flakes.push({
        x: this.dockBounds.left + Math.random() * dockW,
        y: this.menuBarHeight + 10 + Math.random() * 80,
        vx: -14 + Math.random() * 28,
        vy: 90 + Math.random() * 45,
        radius: 2.8,
        opacity: 0.9,
        snowAmount: 3.0,
      });
    }

    this.popups.push({
      x: t.x,
      y: t.y - 26,
      text: this.streak > 1 ? `+1 (${this.streak}x)` : '+1',
      alpha: 1,
      life: 0,
      maxLife: 0.85,
    });
    this.lastEventText = `Direct hit! Bonus snow falling for Snow Giant #${this.giantsBuilt + 1}`;
    this.callbacks.onHit(this.streak);
    this.emitSnapshot();
  }

  private spawnInitialTargets() {
    this.targets = [];
    for (let i = 0; i < 3; i++) {
      this.targets.push(this.createRandomTarget(i));
    }
  }

  private createRandomTarget(slotIndex: number): TargetEntity {
    const styles: TargetStyle[] = ['snowman', 'bullseye', 'pineOrnament'];
    const radius = 24;
    const minX = 110;
    const maxX = Math.max(minX + 120, this.width - 150);
    const minY = this.menuBarHeight + 82;
    const maxY = Math.max(minY + 100, this.dockBounds.top - 165);

    const zoneWidth = (maxX - minX) / 3;
    const zMin = minX + zoneWidth * (slotIndex % 3) + 18;
    const zMax = Math.max(zMin + 20, minX + zoneWidth * ((slotIndex % 3) + 1) - 18);

    return {
      id: this.nextId++,
      x: zMin + Math.random() * (zMax - zMin),
      y: minY + Math.random() * (maxY - minY),
      radius,
      style: styles[slotIndex % styles.length],
      isHit: false,
      popScale: 0.25,
      bobPhase: Math.random() * Math.PI * 2,
    };
  }

  private updateTargets(dt: number) {
    for (let i = 0; i < this.targets.length; i++) {
      const t = this.targets[i];
      t.bobPhase += dt * 1.9;
      if (t.isHit) {
        t.popScale -= dt * 4.5;
        if (t.popScale <= 0.05) {
          this.targets[i] = this.createRandomTarget(i);
        }
      } else if (t.popScale < 1) {
        t.popScale = Math.min(1, t.popScale + dt * 4.5);
      }
    }
  }

  private ballisticVelocity(start: Point, destination: Point): Point {
    const dx = destination.x - start.x;
    const dy = destination.y - start.y;
    const dist = Math.hypot(dx, dy);
    const flightTime = Math.min(Math.max(dist / 520, 0.38), 1.05);
    const vx = dx / flightTime;
    const vy = (dy - 0.5 * DockSnowballEngine.gravity * flightTime * flightTime) / flightTime;
    return this.clampedVelocity(vx, vy);
  }

  private currentAimVelocity(): Point | null {
    if (this.isDragging) {
      const dx = this.dragStart.x - this.dragCurrent.x;
      const dy = this.dragStart.y - this.dragCurrent.y;
      if (Math.hypot(dx, dy) < 10) {
        return this.ballisticVelocity(this.turretPivot, this.dragCurrent);
      }
      return this.clampedVelocity(
        dx * DockSnowballEngine.slingshotPowerScale,
        dy * DockSnowballEngine.slingshotPowerScale
      );
    }
    if (this.showKeyboardPreview) {
      return {
        x: Math.cos(this.keyboardAimAngle) * this.keyboardPower,
        y: -Math.sin(this.keyboardAimAngle) * this.keyboardPower,
      };
    }
    if (this.hoverPoint && this.packedSnowballs > 0) {
      return this.ballisticVelocity(this.turretPivot, this.hoverPoint);
    }
    return null;
  }

  private clampedVelocity(dx: number, dy: number): Point {
    const speed = Math.hypot(dx, dy);
    if (speed <= DockSnowballEngine.maxLaunchSpeed || speed === 0) {
      return { x: dx, y: dy };
    }
    const scale = DockSnowballEngine.maxLaunchSpeed / speed;
    return { x: dx * scale, y: dy * scale };
  }

  private spawnSplat(point: Point, count: number, accent: boolean) {
    for (let i = 0; i < count; i++) {
      const angle = Math.random() * Math.PI * 2;
      const speed = 60 + Math.random() * 190;
      this.particles.push({
        x: point.x,
        y: point.y,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed - 65,
        radius: 2.2 + Math.random() * 3.4,
        alpha: 1,
        life: 0,
        maxLife: 0.38 + Math.random() * 0.42,
        kind: accent && i % 3 === 0 ? 'accent' : 'snow',
      });
    }
  }

  private spawnMuzzleBlast(point: Point, angle: number) {
    for (let i = 0; i < 14; i++) {
      const spread = angle + (Math.random() - 0.5) * 0.84;
      const speed = 110 + Math.random() * 180;
      this.particles.push({
        x: point.x,
        y: point.y,
        vx: Math.cos(spread) * speed,
        vy: Math.sin(spread) * speed,
        radius: 2.4 + Math.random() * 3.4,
        alpha: 0.95,
        life: 0,
        maxLife: 0.24 + Math.random() * 0.28,
        kind: 'snow',
      });
    }
    for (let i = 0; i < 4; i++) {
      const spread = angle + (Math.random() - 0.5) * 0.6;
      const speed = 180 + Math.random() * 160;
      this.particles.push({
        x: point.x,
        y: point.y,
        vx: Math.cos(spread) * speed,
        vy: Math.sin(spread) * speed,
        radius: 1.8 + Math.random() * 1.6,
        alpha: 1,
        life: 0,
        maxLife: 0.16 + Math.random() * 0.14,
        kind: 'accent',
      });
    }
  }

  private updateMuzzleFlashes(dt: number) {
    this.muzzleFlashes = this.muzzleFlashes.filter((flash) => {
      flash.life += dt;
      return flash.life < flash.maxLife;
    });
  }

  private updateParticles(dt: number) {
    this.particles = this.particles.filter((p) => {
      p.life += dt;
      if (p.life >= p.maxLife) return false;
      p.vy += 420 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.alpha = Math.max(0, 1 - p.life / p.maxLife);
      return true;
    });
  }

  private updatePopups(dt: number) {
    this.popups = this.popups.filter((pop) => {
      pop.life += dt;
      if (pop.life >= pop.maxLife) return false;
      pop.y -= dt * 36;
      pop.alpha = Math.max(0, 1 - pop.life / pop.maxLife);
      return true;
    });
  }

  private emitSnapshot() {
    this.callbacks.onSnapshot({
      score: this.score,
      throwsCount: this.throwsCount,
      hitsCount: this.hitsCount,
      streak: this.streak,
      bestStreak: this.bestStreak,
      packedSnowballs: this.packedSnowballs,
      maxSnowballs: this.maxSnowballs,
      scoopProgress: this.scoopProgress,
      giantsBuilt: this.giantsBuilt,
      giantProgress: this.giantProgress,
      giantStageLabel: this.giantStageLabel,
      currentScoops: this.currentScoops,
      currentHits: this.currentHits,
      currentBuildSeconds: Math.round(this.currentBuildSeconds),
      dockSnowRemaining: this.dockSnowRemaining,
      vehicleTask: this.vehicleTask,
      vehicleSkin: this.vehicleSkin,
      vehicleSkinName: this.activeVehicleSkin.displayName,
      weatherMode: this.weatherMode,
      windSpeed: Math.round(this.currentWind),
      autoDrive: this.autoDrive,
      lastEventText: this.lastEventText,
      giantHistory: this.giantHistory,
    });
  }

  // MARK: - Full-Screen Transparent Rendering

  render(ctx: CanvasRenderingContext2D) {
    ctx.clearRect(0, 0, this.width, this.height);

    this.drawWindAtmosphere(ctx);
    this.drawCompletedGiants(ctx);
    this.drawFallingSnow(ctx);
    this.drawDockSnowDrifts(ctx);
    this.drawActiveSnowGiant(ctx);
    this.drawAimPreview(ctx);
    this.drawTargets(ctx);
    this.drawVehicle(ctx);
    this.drawDeliveryClods(ctx);
    this.drawProjectiles(ctx);
    this.drawParticles(ctx);
    this.drawMuzzleFlashes(ctx);
    this.drawPopups(ctx);
  }

  private drawWindAtmosphere(ctx: CanvasRenderingContext2D) {
    if (this.weatherMode === 'calm') return;

    // Soft icy edge mist during Flurry/Blizzard (stays light so wallpaper & icons remain legible)
    const hazeAlpha = this.weatherMode === 'blizzard' ? 0.2 : 0.08;
    const grad = ctx.createRadialGradient(
      this.width / 2,
      this.height / 2,
      Math.min(this.width, this.height) * 0.28,
      this.width / 2,
      this.height / 2,
      Math.max(this.width, this.height) * 0.72
    );
    grad.addColorStop(0, 'rgba(219, 234, 254, 0)');
    grad.addColorStop(1, `rgba(219, 234, 254, ${hazeAlpha})`);
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, this.width, this.height);

    // Sweeping translucent wind ribbons
    const ribbonMult = this.weatherMode === 'blizzard' ? 1.0 : 0.45;
    ctx.save();
    ctx.lineCap = 'round';
    for (const r of this.windRibbons) {
      const rGrad = ctx.createLinearGradient(r.x, r.y, r.x + r.len, r.y + r.len * 0.14);
      rGrad.addColorStop(0, 'rgba(255,255,255,0)');
      rGrad.addColorStop(0.5, `rgba(235,245,255,${(r.alpha * ribbonMult).toFixed(3)})`);
      rGrad.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.strokeStyle = rGrad;
      ctx.lineWidth = this.weatherMode === 'blizzard' ? 2.2 : 1.4;
      ctx.beginPath();
      ctx.moveTo(r.x, r.y);
      ctx.lineTo(r.x + r.len, r.y + r.len * 0.14);
      ctx.stroke();
    }
    ctx.restore();
  }

  private drawFallingSnow(ctx: CanvasRenderingContext2D) {
    const isGusty = Math.abs(this.currentWind) > 80;
    for (const f of this.flakes) {
      if (isGusty && f.radius > 1.7) {
        // Draw crisp diagonal wind-swept snow streaks during strong flurries/blizzards
        const dx = this.currentWind * 0.032;
        const dy = Math.max(4, f.vy * 0.085);
        ctx.beginPath();
        ctx.moveTo(f.x - dx, f.y - dy);
        ctx.lineTo(f.x, f.y);
        ctx.strokeStyle = `rgba(255,255,255,${Math.min(0.95, f.opacity + 0.12).toFixed(2)})`;
        ctx.lineWidth = Math.max(1.2, f.radius * 0.72);
        ctx.lineCap = 'round';
        ctx.stroke();
      } else {
        ctx.beginPath();
        ctx.arc(f.x, f.y, f.radius, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(255,255,255,${f.opacity.toFixed(2)})`;
        ctx.fill();
      }
    }
  }

  private drawDockSnowDrifts(ctx: CanvasRenderingContext2D) {
    const left = this.dockBounds.left;
    const right = this.dockBounds.right;
    const top = this.dockBounds.top;
    const dockW = right - left;
    const n = this.driftBins.length;
    if (dockW <= 0 || n < 2) return;

    const grad = ctx.createLinearGradient(0, top - DockSnowballEngine.maxDriftHeight, 0, top + 4);
    grad.addColorStop(0, 'rgba(255, 255, 255, 0.98)');
    grad.addColorStop(1, 'rgba(218, 235, 252, 0.95)');

    ctx.save();
    ctx.beginPath();
    ctx.moveTo(left + 4, top + 2);
    for (let i = 0; i < n; i++) {
      const px = left + ((i + 0.5) / n) * dockW;
      const py = top - this.driftBins[i];
      if (i === 0) {
        ctx.lineTo(left + 4, top - this.driftBins[0] * 0.55);
      } else {
        const prevX = left + ((i - 0.5) / n) * dockW;
        const prevY = top - this.driftBins[i - 1];
        ctx.quadraticCurveTo(prevX, prevY, (prevX + px) / 2, (prevY + py) / 2);
      }
      if (i === n - 1) {
        ctx.lineTo(right - 4, top - this.driftBins[n - 1] * 0.55);
      }
    }
    ctx.lineTo(right - 4, top + 2);
    ctx.closePath();
    ctx.fillStyle = grad;
    ctx.fill();
    ctx.restore();
  }

  private drawCompletedGiants(ctx: CanvasRenderingContext2D) {
    for (const g of this.completedGiants) {
      const offset = 56 + g.slotIndex * 76;
      const gx = g.side === 'left'
        ? this.dockBounds.left - offset
        : this.dockBounds.right + offset;
      if (gx < 36 || gx > this.width - 36) continue;
      const hopOffset = Math.sin(g.hopProgress * Math.PI) * 18;
      const swayAmp = this.weatherMode === 'blizzard' ? 0.055 : this.weatherMode === 'flurry' ? 0.032 : 0.02;
      const sway = Math.sin(g.swayPhase) * swayAmp + Math.max(0, this.currentWind / 3200);

      ctx.save();
      ctx.translate(gx, this.height - 6 - hopOffset);
      ctx.rotate(sway);
      ctx.scale(g.scale, g.scale);
      this.drawSnowGiantFigure(ctx, 1.0, g.hatColor, g.scarfColor, 1.0);
      ctx.restore();
    }
  }

  private drawActiveSnowGiant(ctx: CanvasRenderingContext2D) {
    const x = this.giantBuildX;
    const y = this.dockBounds.top + 1;
    const bounceScale = 1 + this.activeGiantPulse * 0.065;

    ctx.save();
    ctx.translate(x, y);
    ctx.scale(bounceScale, 1 / Math.sqrt(bounceScale));
    this.drawSnowGiantFigure(
      ctx,
      Math.min(1, this.giantProgress),
      HAT_COLORS[this.giantsBuilt % HAT_COLORS.length],
      SCARF_COLORS[this.giantsBuilt % SCARF_COLORS.length],
      this.giantVisualScale
    );
    ctx.restore();

    // Clean tiny progress readout tucked directly underneath/above build spot
    const pct = Math.min(100, Math.round(this.giantProgress * 100));
    const labelY = y - (this.giantProgress < 0.42 ? 54 : this.giantProgress < 0.74 ? 92 : 136);
    ctx.save();
    ctx.font = '600 10px "JetBrains Mono", monospace';
    ctx.textAlign = 'center';
    ctx.fillStyle = 'rgba(255, 255, 255, 0.9)';
    ctx.shadowColor = 'rgba(0,0,0,0.75)';
    ctx.shadowBlur = 4;
    ctx.fillText(`${pct}%`, x, Math.max(this.menuBarHeight + 18, labelY));
    ctx.restore();
  }

  private drawSnowGiantFigure(
    ctx: CanvasRenderingContext2D,
    progress: number,
    hatColor: string,
    scarfColor: string,
    overallScale: number
  ) {
    ctx.save();
    ctx.scale(overallScale, overallScale);

    // Subtle ground contact shadow
    ctx.beginPath();
    ctx.ellipse(0, 1, 24 + progress * 10, 4.5, 0, 0, Math.PI * 2);
    ctx.fillStyle = 'rgba(0, 0, 0, 0.28)';
    ctx.fill();

    // Tier 1: Base giant snowball (0 -> 0.42)
    const baseP = Math.min(1, progress / 0.42);
    if (baseP > 0.01) {
      const baseR = 8 + baseP * 20; // grows up to r=28 (56px wide base!)
      const baseY = -baseR + 2;
      this.drawShadedSnowball(ctx, 0, baseY, baseR);

      // Tier 2: Middle torso snowball (0.42 -> 0.74)
      if (progress > 0.42) {
        const torsoP = Math.min(1, (progress - 0.42) / 0.32);
        const torsoR = 5 + torsoP * 16; // grows up to r=21
        const torsoY = baseY - baseR * 0.78 - torsoR * 0.68;
        this.drawShadedSnowball(ctx, 0, torsoY, torsoR);

        // Stick arms sprout as torso reaches 50%+
        if (torsoP > 0.45) {
          const armScale = Math.min(1, (torsoP - 0.45) / 0.55);
          ctx.strokeStyle = '#6b4226';
          ctx.lineWidth = 3;
          ctx.lineCap = 'round';
          // Left arm
          ctx.beginPath();
          ctx.moveTo(-torsoR + 3, torsoY);
          ctx.lineTo(-torsoR - 20 * armScale, torsoY - 12 * armScale);
          ctx.stroke();
          // Right arm
          ctx.beginPath();
          ctx.moveTo(torsoR - 3, torsoY);
          ctx.lineTo(torsoR + 20 * armScale, torsoY - 14 * armScale);
          ctx.stroke();
        }

        // Coal buttons
        if (torsoP > 0.6) {
          this.fillCircle(ctx, 0, torsoY - 5, 2.2, '#1f2937');
          this.fillCircle(ctx, 0, torsoY + 3, 2.2, '#1f2937');
          this.fillCircle(ctx, 0, torsoY + 11, 2.2, '#1f2937');
        }

        // Tier 3: Giant Head & Details (0.74 -> 1.0)
        if (progress > 0.74) {
          const headP = Math.min(1, (progress - 0.74) / 0.26);
          const headR = 4 + headP * 12.5; // grows up to r=16.5
          const headY = torsoY - torsoR * 0.78 - headR * 0.72;

          // Cozy scarf
          if (headP > 0.25) {
            ctx.fillStyle = scarfColor;
            ctx.beginPath();
            ctx.roundRect(-headR * 0.95, headY + headR * 0.65, headR * 1.9, 6.5, 3);
            ctx.fill();
            ctx.beginPath();
            ctx.roundRect(headR * 0.35, headY + headR * 0.9, 6, 13 * headP, 2.5);
            ctx.fill();
          }

          this.drawShadedSnowball(ctx, 0, headY, headR);

          // Eyes & carrot nose
          if (headP > 0.55) {
            this.fillCircle(ctx, -5, headY - 3, 2.1, '#0f172a');
            this.fillCircle(ctx, 5, headY - 3, 2.1, '#0f172a');
            ctx.beginPath();
            ctx.moveTo(0, headY + 0.5);
            ctx.lineTo(13 * headP, headY + 3);
            ctx.lineTo(0, headY + 5);
            ctx.closePath();
            ctx.fillStyle = '#f97316';
            ctx.fill();
          }

          // Top hat on completion!
          if (headP > 0.8) {
            const hatLift = (1 - headP) * 18;
            ctx.fillStyle = hatColor;
            ctx.beginPath();
            ctx.roundRect(-16, headY - headR - 1 - hatLift, 32, 4.5, 2);
            ctx.fill();
            ctx.beginPath();
            ctx.roundRect(-10, headY - headR - 18 - hatLift, 20, 18, 2.5);
            ctx.fill();
            ctx.fillStyle = scarfColor;
            ctx.fillRect(-10, headY - headR - 6 - hatLift, 20, 3.2);
          }
        }
      }
    }

    ctx.restore();
  }

  private drawShadedSnowball(ctx: CanvasRenderingContext2D, x: number, y: number, r: number) {
    const grad = ctx.createRadialGradient(x - r * 0.32, y - r * 0.32, r * 0.12, x, y, r);
    grad.addColorStop(0, '#ffffff');
    grad.addColorStop(0.72, '#edf4fc');
    grad.addColorStop(1, '#c3d9ef');
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = grad;
    ctx.fill();
    ctx.strokeStyle = 'rgba(255,255,255,0.65)';
    ctx.lineWidth = 0.8;
    ctx.stroke();
  }

  private drawDeliveryClods(ctx: CanvasRenderingContext2D) {
    for (const c of this.deliveryClods) {
      this.drawShadedSnowball(ctx, c.x, c.y, c.radius);
    }
  }

  private drawAimPreview(ctx: CanvasRenderingContext2D) {
    const vel = this.currentAimVelocity();
    if (!vel) return;
    const origin = this.launcherOrigin;
    const opacityScale = this.isDragging ? 1 : 0.45;

    // Subtle glowing reticle right on the muzzle tip
    this.fillCircle(
      ctx,
      origin.x,
      origin.y,
      6.5,
      `rgba(173, 235, 255, ${(this.isDragging ? 0.35 : 0.22).toFixed(2)})`
    );
    this.fillCircle(
      ctx,
      origin.x,
      origin.y,
      2.6,
      `rgba(255, 255, 255, ${(this.isDragging ? 0.95 : 0.7).toFixed(2)})`
    );

    const windAccel = this.currentWind * 0.72;
    for (let i = 1; i <= 16; i++) {
      const t = i * 0.052;
      const x = origin.x + vel.x * t + 0.5 * windAccel * t * t;
      const y = origin.y + vel.y * t + 0.5 * DockSnowballEngine.gravity * t * t;
      if (y > this.dockBounds.top || x < -10 || x > this.width + 10) break;
      const fade = 1 - i / 17;
      const r = 1.9 + fade * 2.2;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(255, 255, 255, ${(fade * 0.78 * opacityScale).toFixed(2)})`;
      ctx.fill();
    }

    if (this.isDragging) {
      const pullDx = this.dragCurrent.x - this.dragStart.x;
      const pullDy = this.dragCurrent.y - this.dragStart.y;
      const d = Math.hypot(pullDx, pullDy);
      if (d >= 10) {
        const cap = Math.min(d, 72);
        ctx.beginPath();
        ctx.moveTo(origin.x, origin.y);
        ctx.lineTo(origin.x + (pullDx / d) * cap, origin.y + (pullDy / d) * cap);
        ctx.strokeStyle = 'rgba(255, 198, 92, 0.85)';
        ctx.lineWidth = 2.4;
        ctx.lineCap = 'round';
        ctx.stroke();
      }
    }
  }

  private drawVehicle(ctx: CanvasRenderingContext2D) {
    const x = this.vehicleX;
    const y = this.dockBounds.top;
    const f = this.vehicleFacing;
    const bounceY = this.vehicleBounce * 3;
    const skin = this.activeVehicleSkin;

    ctx.save();
    ctx.translate(x, y);

    ctx.beginPath();
    ctx.ellipse(0, 1, 41, 4, 0, 0, Math.PI * 2);
    ctx.fillStyle = 'rgba(0, 0, 0, 0.35)';
    ctx.fill();

    ctx.scale(f, 1);

    // Body/cab reacts with subtle suspension squash on launch while tread stays grounded
    ctx.save();
    ctx.translate(0, bounceY);

    // Headlight beam
    const beam = ctx.createLinearGradient(34, -18, 124, -4);
    beam.addColorStop(0, 'rgba(255, 240, 184, 0.32)');
    beam.addColorStop(1, 'rgba(255, 240, 184, 0)');
    ctx.beginPath();
    ctx.moveTo(32, -21);
    ctx.lineTo(120, -28);
    ctx.lineTo(120, 2);
    ctx.lineTo(32, -13);
    ctx.closePath();
    ctx.fillStyle = beam;
    ctx.fill();

    // Carried little snow load sitting visibly inside the front scoop!
    if (this.carrySnow > 0.04) {
      const moundR = 4 + Math.min(1, this.carrySnow) * 8.5;
      this.drawShadedSnowball(ctx, 37, -10 - moundR * 0.45, moundR);
    }

    // Front curved snowplow scoop
    ctx.beginPath();
    ctx.moveTo(32, -14);
    ctx.lineTo(44, -2);
    ctx.quadraticCurveTo(49, -1, 47, -8);
    ctx.quadraticCurveTo(44, -18, 36, -22);
    ctx.closePath();
    ctx.fillStyle = '#d1d5db';
    ctx.fill();
    ctx.strokeStyle = '#64748b';
    ctx.lineWidth = 1.2;
    ctx.stroke();
    ctx.fillStyle = skin.beaconColor;
    ctx.fillRect(43, -5, 4, 3);

    // Rear flatbed carrying throwable snowballs
    ctx.fillStyle = '#334155';
    ctx.beginPath();
    ctx.roundRect(-36, -18, 38, 6, 2);
    ctx.fill();

    const positions = [
      { bx: -26, by: -22 },
      { bx: -14, by: -22 },
      { bx: -2, by: -22 },
      { bx: -20, by: -31 },
      { bx: -8, by: -31 },
      { bx: -14, by: -40 },
    ];
    for (let i = 0; i < Math.min(this.packedSnowballs, positions.length); i++) {
      this.drawShadedSnowball(ctx, positions[i].bx, positions[i].by, 5.5);
    }

    // Alpine Snowcat main chassis using active VehicleSkin
    ctx.fillStyle = skin.bodyColor;
    ctx.beginPath();
    ctx.roundRect(-34, -18, 67, 11, 3);
    ctx.fill();

    // Cab housing
    ctx.beginPath();
    ctx.moveTo(0, -18);
    ctx.lineTo(0, -35);
    ctx.lineTo(20, -35);
    ctx.lineTo(31, -24);
    ctx.lineTo(31, -18);
    ctx.closePath();
    ctx.fillStyle = skin.cabColor;
    ctx.fill();

    ctx.fillStyle = skin.stripeColor;
    ctx.fillRect(0, -20, 31, 2.3);

    ctx.beginPath();
    ctx.moveTo(14, -32);
    ctx.lineTo(19, -32);
    ctx.lineTo(28, -24);
    ctx.lineTo(14, -24);
    ctx.closePath();
    ctx.fillStyle = skin.windshieldColor;
    ctx.fill();

    // Built-in side scoop carry bar (shows the little snow load going to the Snow Giant!)
    ctx.fillStyle = '#1e293b';
    ctx.beginPath();
    ctx.roundRect(-24, -15, 22, 5, 2);
    ctx.fill();
    const fillVal = Math.min(1, this.carrySnow / 0.48);
    if (fillVal > 0.03) {
      ctx.fillStyle = '#f8fafc';
      ctx.beginPath();
      ctx.roundRect(-23, -14, Math.max(2, 20 * fillVal), 3, 1.5);
      ctx.fill();
    }

    ctx.beginPath();
    ctx.arc(31, -19, 2.4, 0, Math.PI * 2);
    ctx.fillStyle = '#fef08a';
    ctx.fill();

    // Roof turret pedestal mount
    ctx.fillStyle = '#1e293b';
    ctx.beginPath();
    ctx.roundRect(3, -39, 14, 5, 2);
    ctx.fill();

    ctx.restore();

    // Rubber tread track
    ctx.fillStyle = '#18181b';
    ctx.beginPath();
    ctx.roundRect(-36, -11, 68, 12, 6);
    ctx.fill();
    ctx.strokeStyle = '#3f3f46';
    ctx.lineWidth = 1.4;
    ctx.stroke();

    for (let i = 0; i < 4; i++) {
      ctx.save();
      ctx.translate(-27 + i * 16.5, -5);
      ctx.rotate(this.wheelAngle);
      ctx.beginPath();
      ctx.arc(0, 0, 3.8, 0, Math.PI * 2);
      ctx.fillStyle = '#cbd5e1';
      ctx.fill();
      ctx.strokeStyle = '#475569';
      ctx.lineWidth = 1.1;
      ctx.beginPath();
      ctx.moveTo(-2.8, 0);
      ctx.lineTo(2.8, 0);
      ctx.stroke();
      ctx.restore();
    }

    ctx.restore();

    // Rotating roof-mounted snow cannon turret drawn in unflipped world coordinates
    const pivot = this.turretPivot;
    const recoil = this.turretRecoil * 7;
    const barrelLen = DockSnowballEngine.turretBarrelLength;
    ctx.save();
    ctx.translate(pivot.x, pivot.y);
    ctx.rotate(this.effectiveAimAngle);

    const barrelGrad = ctx.createLinearGradient(0, -4.5, 0, 4.5);
    barrelGrad.addColorStop(0, '#6b7280');
    barrelGrad.addColorStop(0.45, '#cbd5e1');
    barrelGrad.addColorStop(1, '#334155');
    ctx.fillStyle = barrelGrad;
    ctx.strokeStyle = '#1e293b';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.roundRect(-5 - recoil, -4.2, barrelLen + 4, 8.4, 2.2);
    ctx.fill();
    ctx.stroke();

    // Skin accent collar band
    ctx.fillStyle = skin.beaconColor;
    ctx.fillRect(barrelLen - 9 - recoil, -4.6, 3.6, 9.2);

    // Flared muzzle lip
    ctx.fillStyle = '#1f2937';
    ctx.strokeStyle = 'rgba(203, 213, 225, 0.65)';
    ctx.lineWidth = 0.8;
    ctx.beginPath();
    ctx.roundRect(barrelLen - 3 - recoil, -5.6, 4.4, 11.2, 1.4);
    ctx.fill();
    ctx.stroke();

    // Pivot hinge cap
    this.fillCircle(ctx, 0, 0, 5.5, '#1f2937');
    this.fillCircle(ctx, 0, 0, 3.2, skin.beaconColor);
    this.fillCircle(ctx, -1, -1, 1.1, 'rgba(255, 255, 255, 0.65)');

    ctx.restore();
  }

  private drawTargets(ctx: CanvasRenderingContext2D) {
    for (const t of this.targets) {
      const bobY = t.y + Math.sin(t.bobPhase) * 4;
      const r = t.radius * t.popScale;
      if (r <= 0.6) continue;

      ctx.beginPath();
      ctx.arc(t.x, bobY, r + 5, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(255, 255, 255, 0.14)';
      ctx.fill();

      if (t.style === 'bullseye') {
        this.fillCircle(ctx, t.x, bobY, r, '#e03d3d');
        this.fillCircle(ctx, t.x, bobY, r * 0.68, '#ffffff');
        this.fillCircle(ctx, t.x, bobY, r * 0.38, '#e03d3d');
        this.fillCircle(ctx, t.x, bobY, r * 0.16, '#ffd647');
      } else if (t.style === 'snowman') {
        this.fillCircle(ctx, t.x, bobY + r * 0.28, r * 0.78, '#ffffff');
        const headY = bobY - r * 0.42;
        this.fillCircle(ctx, t.x, headY, r * 0.52, '#ffffff');
        ctx.fillStyle = '#db3d42';
        ctx.beginPath();
        ctx.roundRect(t.x - r * 0.48, bobY - r * 0.12, r * 0.96, r * 0.24, 3);
        ctx.fill();
        this.fillCircle(ctx, t.x - r * 0.16, headY - r * 0.08, Math.max(1.5, r * 0.09), '#111827');
        this.fillCircle(ctx, t.x + r * 0.16, headY - r * 0.08, Math.max(1.5, r * 0.09), '#111827');
        ctx.beginPath();
        ctx.moveTo(t.x, headY + r * 0.04);
        ctx.lineTo(t.x + r * 0.44, headY + r * 0.14);
        ctx.lineTo(t.x, headY + r * 0.2);
        ctx.closePath();
        ctx.fillStyle = '#f97316';
        ctx.fill();
      } else {
        this.fillCircle(ctx, t.x, bobY, r * 0.95, '#2e9e7a');
        this.fillCircle(ctx, t.x, bobY, r * 0.66, '#f0c747');
        this.fillCircle(ctx, t.x, bobY, r * 0.36, '#e04247');
        ctx.fillStyle = '#ebd16b';
        ctx.beginPath();
        ctx.roundRect(t.x - r * 0.26, bobY - r * 1.15, r * 0.52, r * 0.28, 2);
        ctx.fill();
      }
    }
  }

  private drawProjectiles(ctx: CanvasRenderingContext2D) {
    const r = DockSnowballEngine.snowballRadius;
    for (const p of this.projectiles) {
      p.trail.forEach((pt, idx) => {
        const progress = idx / Math.max(p.trail.length, 1);
        const tr = r * (0.22 + 0.52 * progress);
        ctx.beginPath();
        ctx.arc(pt.x, pt.y, tr, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(255,255,255,${(progress * 0.36).toFixed(2)})`;
        ctx.fill();
      });

      this.drawShadedSnowball(ctx, p.x, p.y, r);
    }
  }

  private drawParticles(ctx: CanvasRenderingContext2D) {
    for (const p of this.particles) {
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.radius, 0, Math.PI * 2);
      ctx.fillStyle =
        p.kind === 'accent'
          ? `rgba(255, 212, 82, ${p.alpha.toFixed(2)})`
          : `rgba(255, 255, 255, ${p.alpha.toFixed(2)})`;
      ctx.fill();
    }
  }

  private drawMuzzleFlashes(ctx: CanvasRenderingContext2D) {
    for (const flash of this.muzzleFlashes) {
      const progress = flash.life / flash.maxLife;
      const fade = Math.max(0, 1 - progress);

      // Expanding icy shockwave ring drifting forward along the barrel axis
      const ringDist = progress * 20;
      const ringRadius = 5 + progress * 22;
      const rx = flash.x + Math.cos(flash.angle) * ringDist;
      const ry = flash.y + Math.sin(flash.angle) * ringDist;
      ctx.beginPath();
      ctx.arc(rx, ry, ringRadius, 0, Math.PI * 2);
      ctx.strokeStyle = `rgba(184, 240, 255, ${(fade * 0.85).toFixed(2)})`;
      ctx.lineWidth = Math.max(0.8, 3.2 * fade);
      ctx.stroke();

      // Bright directional muzzle flare cone during first ~45% of lifetime
      if (progress < 0.45) {
        const flareFade = 1 - progress / 0.45;
        ctx.save();
        ctx.translate(flash.x, flash.y);
        ctx.rotate(flash.angle);

        const grad = ctx.createLinearGradient(0, 0, 28, 0);
        grad.addColorStop(0, `rgba(255, 255, 255, ${(flareFade * 0.95).toFixed(2)})`);
        grad.addColorStop(0.55, `rgba(255, 224, 143, ${(flareFade * 0.72).toFixed(2)})`);
        grad.addColorStop(1, 'rgba(255, 224, 143, 0)');

        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(24 * flareFade + 8, -(9 * flareFade + 4));
        ctx.lineTo(16 * flareFade + 6, 0);
        ctx.lineTo(24 * flareFade + 8, 9 * flareFade + 4);
        ctx.closePath();
        ctx.fillStyle = grad;
        ctx.fill();

        this.fillCircle(
          ctx,
          0,
          0,
          7 * flareFade + 3,
          `rgba(255, 255, 255, ${(flareFade * 0.92).toFixed(2)})`
        );
        ctx.restore();
      }
    }
  }

  private drawPopups(ctx: CanvasRenderingContext2D) {
    ctx.font = '700 13px "Plus Jakarta Sans", sans-serif';
    ctx.textAlign = 'center';
    for (const pop of this.popups) {
      ctx.fillStyle = `rgba(255, 236, 128, ${pop.alpha.toFixed(2)})`;
      ctx.fillText(pop.text, pop.x, pop.y);
    }
  }

  private fillCircle(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, color: string) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
  }
}
