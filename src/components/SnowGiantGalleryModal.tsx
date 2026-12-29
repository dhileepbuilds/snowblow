import { useEffect, useMemo, useState } from 'react';
import {
  Award,
  Clock,
  CloudSnow,
  Crown,
  Flame,
  Shovel,
  Snowflake,
  Target,
  Trash2,
  X,
} from 'lucide-react';
import { ScreenGameSnapshot, SnowGiantRecord } from '../game/dockSnowballEngine';

interface SnowGiantGalleryModalProps {
  snap: ScreenGameSnapshot;
  onClose: () => void;
  onAddSnow: () => void;
  onClearGallery: () => void;
}

type GalleryTab = 'giants' | 'badges';

interface MilestoneBadge {
  id: string;
  title: string;
  requirement: string;
  earned: boolean;
  progressText: string;
  icon: typeof Award;
}

function formatDuration(seconds: number): string {
  const s = Math.max(0, Math.round(seconds));
  if (s < 60) return `${s}s`;
  const m = Math.floor(s / 60);
  const rem = s % 60;
  return `${m}m ${rem}s`;
}

function formatTimestamp(iso: string): string {
  try {
    return new Date(iso).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' });
  } catch {
    return '';
  }
}

function SnowGiantPortrait({
  hatColor,
  scarfColor,
  progress = 1,
}: {
  hatColor: string;
  scarfColor: string;
  progress?: number;
}) {
  const showTorso = progress > 0.42;
  const showHead = progress > 0.74;
  return (
    <svg viewBox="0 0 110 120" className="h-[104px] w-[96px]" aria-hidden="true">
      {/* Ground shadow */}
      <ellipse cx="55" cy="112" rx="30" ry="4.5" fill="rgba(0,0,0,0.28)" />

      {/* Stick arms */}
      {showTorso && (
        <g stroke="#7c4d2d" strokeWidth="3.2" strokeLinecap="round">
          <line x1="36" y1="68" x2="14" y2="54" />
          <line x1="74" y1="68" x2="96" y2="52" />
        </g>
      )}

      {/* Base snowball */}
      <circle cx="55" cy="91" r={showTorso ? 22 : Math.max(10, (progress / 0.42) * 22)} fill="#edf5ff" />
      <circle cx="48" cy="84" r={showTorso ? 7 : 3} fill="#ffffff" opacity="0.85" />

      {/* Middle torso */}
      {showTorso && (
        <>
          <circle cx="55" cy="65" r="16.5" fill="#f3f8ff" />
          <circle cx="49" cy="59" r="5" fill="#ffffff" opacity="0.85" />
          <circle cx="55" cy="61" r="1.9" fill="#1e293b" />
          <circle cx="55" cy="67.5" r="1.9" fill="#1e293b" />
          <circle cx="55" cy="74" r="1.9" fill="#1e293b" />
        </>
      )}

      {/* Head, scarf, face & hat */}
      {showHead && (
        <>
          <rect x="40" y="47" width="30" height="6" rx="3" fill={scarfColor} />
          <rect x="59" y="51" width="5.5" height="12" rx="2.5" fill={scarfColor} />
          <circle cx="55" cy="39" r="12.5" fill="#f8fbff" />
          <circle cx="50.5" cy="36" r="1.9" fill="#0f172a" />
          <circle cx="59.5" cy="36" r="1.9" fill="#0f172a" />
          <polygon points="55,39.5 66,42 55,44" fill="#f97316" />
          {/* Top hat */}
          <rect x="41" y="24" width="28" height="4" rx="2" fill={hatColor} />
          <rect x="46" y="10" width="18" height="15" rx="2" fill={hatColor} />
          <rect x="46" y="20" width="18" height="3" fill={scarfColor} />
        </>
      )}
    </svg>
  );
}

export function SnowGiantGalleryModal({
  snap,
  onClose,
  onAddSnow,
  onClearGallery,
}: SnowGiantGalleryModalProps) {
  const [tab, setTab] = useState<GalleryTab>('giants');
  const [confirmClear, setConfirmClear] = useState(false);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [onClose]);

  const stats = useMemo(() => {
    const history = snap.giantHistory;
    const totalGiants = history.length;
    const totalScoops = history.reduce((sum, g) => sum + g.scoopsDelivered, 0) + snap.currentScoops;
    const fastest = totalGiants > 0 ? Math.min(...history.map((g) => g.buildTimeSeconds)) : null;
    const tallest = totalGiants > 0 ? Math.max(...history.map((g) => g.heightMeters)) : null;
    const maxScoops = totalGiants > 0 ? Math.max(...history.map((g) => g.scoopsDelivered)) : 0;
    const totalHits = history.reduce((sum, g) => sum + g.hitsDuringBuild, 0) + snap.currentHits;

    const badges: MilestoneBadge[] = [
      {
        id: 'first',
        title: 'First Giant',
        requirement: 'Finish your very first Snow Giant on the Dock.',
        earned: totalGiants >= 1,
        progressText: `${Math.min(totalGiants, 1)}/1`,
        icon: Snowflake,
      },
      {
        id: 'squad',
        title: 'Snow Squad',
        requirement: 'Build 3 completed Snow Giants.',
        earned: totalGiants >= 3,
        progressText: `${Math.min(totalGiants, 3)}/3`,
        icon: Award,
      },
      {
        id: 'speed',
        title: 'Rapid Sculptor',
        requirement: 'Complete a Snow Giant in 30 seconds or less.',
        earned: fastest !== null && fastest <= 30,
        progressText: fastest !== null ? `Best ${fastest}s` : 'No record yet',
        icon: Clock,
      },
      {
        id: 'sharp',
        title: 'Sharp Thrower',
        requirement: 'Land 3 snowball target hits to rain bonus snow.',
        earned: totalHits >= 3 || snap.hitsCount >= 3,
        progressText: `${Math.min(Math.max(totalHits, snap.hitsCount), 3)}/3`,
        icon: Target,
      },
      {
        id: 'sweeper',
        title: 'High Roller',
        requirement: 'Build a Snow Giant using 14+ little snow deliveries.',
        earned: maxScoops >= 14,
        progressText: `${Math.min(maxScoops, 14)}/14 scoops`,
        icon: Shovel,
      },
      {
        id: 'collector',
        title: 'Giant Collector',
        requirement: 'Build 5 towering Snow Giants.',
        earned: totalGiants >= 5,
        progressText: `${Math.min(totalGiants, 5)}/5`,
        icon: Crown,
      },
    ];

    const earnedCount = badges.filter((b) => b.earned).length;
    return { totalGiants, totalScoops, fastest, tallest, badges, earnedCount };
  }, [snap.giantHistory, snap.currentScoops, snap.currentHits, snap.hitsCount]);

  const newestFirst: SnowGiantRecord[] = useMemo(
    () => [...snap.giantHistory].reverse(),
    [snap.giantHistory]
  );

  const activePct = Math.min(100, Math.round(snap.giantProgress * 100));

  return (
    <div
      className="fixed inset-0 z-[60] flex items-center justify-center bg-black/55 p-4 backdrop-blur-sm"
      onPointerDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
      role="dialog"
      aria-modal="true"
      aria-label="Snow Giants Gallery"
    >
      <div className="flex max-h-[82vh] w-full max-w-[820px] flex-col overflow-hidden rounded-[16px] border border-white/15 bg-[#11192c]/94 text-white shadow-[0_32px_90px_rgba(0,0,0,0.68)] backdrop-blur-2xl">
        {/* Header */}
        <div className="flex shrink-0 items-center justify-between gap-4 border-b border-white/10 px-6 py-4">
          <div className="min-w-0">
            <h2 className="text-[18px] font-semibold tracking-[-0.01em] text-white">
              Snow Giants Gallery
            </h2>
            <p className="mt-0.5 text-[12px] text-white/60">
              {stats.totalGiants} built · {stats.totalScoops} scoops delivered · {stats.earnedCount}/{stats.badges.length} badges earned
            </p>
          </div>

          <div className="flex items-center gap-3 shrink-0">
            <div className="flex items-center gap-1 rounded-lg bg-white/8 p-1">
              <button
                type="button"
                onClick={() => setTab('giants')}
                className={`rounded-md px-3 py-1.5 text-[12px] font-medium transition-colors whitespace-nowrap cursor-pointer ${
                  tab === 'giants'
                    ? 'bg-white text-[#0f172a] shadow-sm'
                    : 'text-white/70 hover:text-white'
                }`}
              >
                All Giants ({stats.totalGiants})
              </button>
              <button
                type="button"
                onClick={() => setTab('badges')}
                className={`rounded-md px-3 py-1.5 text-[12px] font-medium transition-colors whitespace-nowrap cursor-pointer ${
                  tab === 'badges'
                    ? 'bg-white text-[#0f172a] shadow-sm'
                    : 'text-white/70 hover:text-white'
                }`}
              >
                Badges ({stats.earnedCount}/{stats.badges.length})
              </button>
            </div>

            <button
              type="button"
              onClick={onClose}
              aria-label="Close gallery"
              className="flex h-8 w-8 items-center justify-center rounded-lg text-white/65 hover:bg-white/12 hover:text-white transition-colors cursor-pointer"
            >
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        {/* Summary Metrics Strip */}
        <div className="grid shrink-0 grid-cols-2 gap-4 border-b border-white/10 bg-white/[0.025] px-6 py-3.5 sm:grid-cols-4">
          <StatCell label="Giants Built" value={`${stats.totalGiants}`} />
          <StatCell label="Snow Scoops" value={`${stats.totalScoops}`} />
          <StatCell
            label="Fastest Build"
            value={stats.fastest !== null ? formatDuration(stats.fastest) : '—'}
          />
          <StatCell
            label="Tallest Giant"
            value={stats.tallest !== null ? `${stats.tallest.toFixed(1)}m` : '—'}
          />
        </div>

        {/* Body */}
        <div className="flex-1 overflow-y-auto px-6 py-5">
          {tab === 'giants' ? (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {/* Live In-Progress Snow Giant Card */}
              <div className="flex flex-col rounded-xl border border-dashed border-white/22 bg-white/[0.03] p-4">
                <div className="flex items-center justify-between text-[11px] text-white/65">
                  <span>In progress · #{snap.giantsBuilt + 1}</span>
                  <span className="font-mono text-[#ffd873] tabular-nums">{activePct}%</span>
                </div>

                <div className="my-2 flex justify-center">
                  <SnowGiantPortrait
                    hatColor="#334155"
                    scarfColor="#2f7ee6"
                    progress={snap.giantProgress}
                  />
                </div>

                <div className="text-[14px] font-semibold text-white">
                  Sculpting {snap.giantStageLabel}
                </div>
                <div className="mt-2 h-1.5 w-full overflow-hidden rounded-full bg-white/10">
                  <div
                    className="h-full rounded-full bg-[#3b82f6] transition-all duration-200"
                    style={{ width: `${activePct}%` }}
                  />
                </div>

                <div className="mt-3 flex items-center justify-between text-[11px] text-white/60 tabular-nums">
                  <span>{snap.currentScoops} scoops</span>
                  <span>{formatDuration(snap.currentBuildSeconds)}</span>
                </div>

                <button
                  type="button"
                  onClick={onAddSnow}
                  className="mt-3 flex w-full items-center justify-center gap-1.5 rounded-lg bg-white/12 px-3 py-1.5 text-[11px] font-medium text-white hover:bg-white/20 transition-colors cursor-pointer"
                >
                  <CloudSnow className="h-3.5 w-3.5" aria-hidden="true" />
                  Add Snow to Speed Up
                </button>
              </div>

              {/* Completed Snow Giants */}
              {newestFirst.map((giant) => (
                <article
                  key={giant.id}
                  className="flex flex-col rounded-xl border border-white/12 bg-white/[0.045] p-4 transition-colors hover:bg-white/[0.07]"
                >
                  <div className="flex items-center justify-between gap-2 text-[11px]">
                    <span className="flex items-center gap-1.5 font-medium text-[#ffd873] whitespace-nowrap">
                      <Flame className="h-3 w-3" aria-hidden="true" />
                      {giant.badgeTitle}
                    </span>
                    <span className="text-white/45 tabular-nums">
                      {formatTimestamp(giant.completedAt)}
                    </span>
                  </div>

                  <div className="my-2 flex justify-center">
                    <SnowGiantPortrait
                      hatColor={giant.hatColor}
                      scarfColor={giant.scarfColor}
                      progress={1}
                    />
                  </div>

                  <h3 className="text-[14px] font-semibold text-white truncate">{giant.name}</h3>

                  <div className="mt-2.5 grid grid-cols-2 gap-x-3 gap-y-1.5 border-t border-white/10 pt-2.5 text-[11px]">
                    <MetricRow label="Height" value={`${giant.heightMeters.toFixed(1)}m`} />
                    <MetricRow label="Scoops" value={`${giant.scoopsDelivered}`} />
                    <MetricRow label="Time" value={formatDuration(giant.buildTimeSeconds)} />
                    <MetricRow label="Hits" value={`${giant.hitsDuringBuild}`} />
                  </div>
                </article>
              ))}

              {newestFirst.length === 0 && (
                <div className="sm:col-span-1 lg:col-span-2 flex flex-col items-center justify-center rounded-xl border border-white/8 bg-white/[0.02] p-6 text-center">
                  <Snowflake className="h-7 w-7 text-white/35" aria-hidden="true" />
                  <p className="mt-2.5 text-[14px] font-medium text-white/85">
                    Your first Snow Giant is taking shape
                  </p>
                  <p className="mt-1 max-w-[300px] text-[12px] text-white/55">
                    Watch the snowcat sweep snow off the Dock—once it hits 100%, your finished giant and its earned badge appear here.
                  </p>
                </div>
              )}
            </div>
          ) : (
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              {stats.badges.map((badge) => {
                const Icon = badge.icon;
                return (
                  <div
                    key={badge.id}
                    className={`flex items-start gap-3.5 rounded-xl border p-4 transition-colors ${
                      badge.earned
                        ? 'border-[#ffd873]/35 bg-[#ffd873]/[0.07]'
                        : 'border-white/10 bg-white/[0.025] opacity-75'
                    }`}
                  >
                    <div
                      className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-lg ${
                        badge.earned
                          ? 'bg-[#ffd873]/20 text-[#ffd873]'
                          : 'bg-white/8 text-white/45'
                      }`}
                    >
                      <Icon className="h-5 w-5" aria-hidden="true" />
                    </div>
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center justify-between gap-2">
                        <h3 className="text-[14px] font-semibold text-white">{badge.title}</h3>
                        <span
                          className={`text-[11px] font-medium whitespace-nowrap tabular-nums ${
                            badge.earned ? 'text-[#ffd873]' : 'text-white/50'
                          }`}
                        >
                          {badge.earned ? 'Earned' : `Locked · ${badge.progressText}`}
                        </span>
                      </div>
                      <p className="mt-1 text-[12px] leading-relaxed text-white/60">
                        {badge.requirement}
                      </p>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>

        {/* Footer */}
        <div className="flex shrink-0 items-center justify-between gap-4 border-t border-white/10 bg-white/[0.02] px-6 py-3 text-[12px]">
          <span className="text-white/50">
            Saved locally · Press Esc to return to the desktop
          </span>

          <div className="flex items-center gap-3 shrink-0">
            {stats.totalGiants > 0 &&
              (confirmClear ? (
                <div className="flex items-center gap-2">
                  <span className="text-white/65">Clear all?</span>
                  <button
                    type="button"
                    onClick={() => {
                      onClearGallery();
                      setConfirmClear(false);
                    }}
                    className="rounded-md bg-[#e03d3d] px-2.5 py-1 text-[11px] font-semibold text-white hover:bg-[#ef4444] cursor-pointer"
                  >
                    Confirm
                  </button>
                  <button
                    type="button"
                    onClick={() => setConfirmClear(false)}
                    className="rounded-md bg-white/10 px-2.5 py-1 text-[11px] text-white/80 hover:bg-white/18 cursor-pointer"
                  >
                    Cancel
                  </button>
                </div>
              ) : (
                <button
                  type="button"
                  onClick={() => setConfirmClear(true)}
                  className="flex items-center gap-1.5 rounded-md px-2.5 py-1 text-[11px] text-white/60 hover:bg-white/10 hover:text-white transition-colors cursor-pointer"
                >
                  <Trash2 className="h-3.5 w-3.5" aria-hidden="true" />
                  Clear Gallery
                </button>
              ))}
            <button
              type="button"
              onClick={onClose}
              className="rounded-md bg-white/14 px-3.5 py-1 text-[12px] font-medium text-white hover:bg-white/22 transition-colors cursor-pointer"
            >
              Done
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}

function StatCell({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <div className="text-[11px] text-white/55">{label}</div>
      <div className="mt-0.5 font-mono text-[17px] font-semibold text-white tabular-nums">
        {value}
      </div>
    </div>
  );
}

function MetricRow({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-center justify-between gap-2">
      <span className="text-white/50">{label}</span>
      <span className="font-mono text-white/90 tabular-nums">{value}</span>
    </div>
  );
}
