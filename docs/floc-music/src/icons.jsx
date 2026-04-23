// SF Symbols–style line icons. All use currentColor and stroke 1.75.

const Icon = ({ d, size = 22, stroke = 1.75, fill = 'none', filled = false, style, children, viewBox = '0 0 24 24' }) => (
  <svg width={size} height={size} viewBox={viewBox} fill={fill} stroke="currentColor" strokeWidth={stroke} strokeLinecap="round" strokeLinejoin="round" style={style}>
    {children || <path d={d} />}
  </svg>
);

const SearchIcon = (p) => <Icon {...p}><circle cx="11" cy="11" r="7" /><path d="m20 20-3.5-3.5" /></Icon>;
const PersonIcon = (p) => <Icon {...p}><circle cx="12" cy="8" r="3.6" /><path d="M4.5 20c.9-3.7 4-5.6 7.5-5.6s6.6 1.9 7.5 5.6" /></Icon>;
const MoreIcon = (p) => <Icon {...p}><circle cx="5" cy="12" r="1.2" fill="currentColor" /><circle cx="12" cy="12" r="1.2" fill="currentColor" /><circle cx="19" cy="12" r="1.2" fill="currentColor" /></Icon>;
const DownloadIcon = (p) => <Icon {...p}><path d="M12 4v12" /><path d="m7 11 5 5 5-5" /><path d="M5 20h14" /></Icon>;
const CloudFilled = (p) => <Icon {...p}><path d="M7.5 18.5a4.5 4.5 0 0 1-.6-8.96A5.5 5.5 0 0 1 17.6 10.7 3.9 3.9 0 0 1 17 18.5H7.5Z" fill="currentColor" stroke="none"/></Icon>;
const PlayIcon = (p) => <Icon {...p}><path d="M7.5 5.2v13.6L19 12 7.5 5.2Z" fill="currentColor" stroke="none"/></Icon>;
const PauseIcon = (p) => <Icon {...p}><rect x="7" y="5" width="3.6" height="14" rx="1" fill="currentColor" stroke="none"/><rect x="13.4" y="5" width="3.6" height="14" rx="1" fill="currentColor" stroke="none"/></Icon>;
const PrevIcon = (p) => <Icon {...p}><path d="M18 5 8.5 12 18 19V5Z" fill="currentColor" stroke="none" /><rect x="5" y="5" width="2" height="14" rx="1" fill="currentColor" stroke="none"/></Icon>;
const NextIcon = (p) => <Icon {...p}><path d="M6 5l9.5 7L6 19V5Z" fill="currentColor" stroke="none" /><rect x="17" y="5" width="2" height="14" rx="1" fill="currentColor" stroke="none"/></Icon>;
const ShuffleIcon = (p) => <Icon {...p}><path d="M4 6h3l10 12h3" /><path d="m18 4 3 2-3 2" /><path d="M4 18h3l3-3.6" /><path d="M14 9.5 17 6h4" /><path d="m18 16 3 2-3 2" /></Icon>;
const RepeatIcon = (p) => <Icon {...p}><path d="M6 7h11a3 3 0 0 1 3 3v1" /><path d="m17 4 3 3-3 3" /><path d="M18 17H7a3 3 0 0 1-3-3v-1" /><path d="m7 20-3-3 3-3" /></Icon>;
const HeartIcon = ({ filled, ...p }) => <Icon {...p}><path d="M12 20s-7-4.5-9.2-9.2C1.4 7.7 3.3 4.5 6.5 4.5c2 0 3.5 1.1 5.5 3.4 2-2.3 3.5-3.4 5.5-3.4 3.2 0 5.1 3.2 3.7 6.3C19 15.5 12 20 12 20Z" fill={filled ? 'currentColor' : 'none'}/></Icon>;
const ChevronLeft = (p) => <Icon {...p}><path d="m15 5-7 7 7 7" /></Icon>;
const ChevronDown = (p) => <Icon {...p}><path d="m5 9 7 7 7-7" /></Icon>;
const ChevronRight = (p) => <Icon {...p}><path d="m9 5 7 7-7 7" /></Icon>;
const GearIcon = (p) => <Icon {...p}><circle cx="12" cy="12" r="3" /><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></Icon>;
const PlusIcon = (p) => <Icon {...p}><path d="M12 5v14M5 12h14" /></Icon>;
const MusicNoteIcon = (p) => <Icon {...p}><path d="M9 18.5a2.5 2.5 0 1 1-2.5-2.5c.9 0 1.7.4 2.2 1V5l9-2v12.5a2.5 2.5 0 1 1-2.5-2.5c.9 0 1.7.4 2.2 1"/></Icon>;
const LyricsIcon = (p) => <Icon {...p}><path d="M3 6h10M3 10h14M3 14h10M3 18h7" /></Icon>;
const SparkleIcon = (p) => <Icon {...p}><path d="M12 3v4M12 17v4M3 12h4M17 12h4M5.6 5.6 8 8M16 16l2.4 2.4M18.4 5.6 16 8M8 16l-2.4 2.4" /></Icon>;
const AirplayIcon = (p) => <Icon {...p}><path d="M4 17V5h16v12h-3" /><path d="m8 21 4-5 4 5H8Z" fill="currentColor" stroke="none"/></Icon>;
const QueueIcon = (p) => <Icon {...p}><path d="M4 6h13M4 12h13M4 18h9" /><circle cx="20" cy="18" r="2" fill="currentColor" stroke="none"/></Icon>;
const CheckIcon = (p) => <Icon {...p}><path d="m5 12 5 5 9-11"/></Icon>;

Object.assign(window, {
  Icon, SearchIcon, PersonIcon, MoreIcon, DownloadIcon, CloudFilled,
  PlayIcon, PauseIcon, PrevIcon, NextIcon, ShuffleIcon, RepeatIcon,
  HeartIcon, ChevronLeft, ChevronDown, ChevronRight, GearIcon, PlusIcon,
  MusicNoteIcon, LyricsIcon, SparkleIcon, AirplayIcon, QueueIcon, CheckIcon,
});
