import { useState } from 'react';
import {
  ArrowLeft, Bell, BookOpen, ChevronRight, Compass, Crown, Flame,
  Gamepad2, Heart, Home, Library, LockKeyhole, Play, Search, Settings,
  Sparkles, Star, UserRound, Wallet, Zap
} from 'lucide-react';

type Tab = 'home' | 'worlds' | 'journey' | 'profile';
type Story = { id: string; title: string; genre: string; description: string; chapters: number; tag: string; art: string; progress?: number };

const stories: Story[] = [
  { id: 'midnight', title: 'MIDNIGHT ECHO', genre: 'Romance  •  Mystery', description: 'A city that never sleeps. A voice that only you can hear. Every secret brings you closer to the truth — and to someone you were never meant to meet.', chapters: 8, tag: 'FEATURED WORLD', art: 'midnight' },
  { id: 'ashes', title: 'ASHES OF EDEN', genre: 'Fantasy  •  Adventure', description: 'The old kingdoms have fallen. An unexpected power awakens in you, and the fate of the last free city rests on your next decision.', chapters: 12, tag: 'NEW STORY', art: 'ashes' },
  { id: 'redline', title: 'REDLINE HEARTS', genre: 'Drama  •  Slice of life', description: 'One final season. One impossible promise. Can you rewrite a future that everyone else has already decided?', chapters: 6, tag: 'COMING SOON', art: 'redline' },
];

const nav: { id: Tab; label: string; icon: typeof Home }[] = [
  { id: 'home', label: 'Home', icon: Home },
  { id: 'worlds', label: 'Worlds', icon: Compass },
  { id: 'journey', label: 'My Journey', icon: Library },
  { id: 'profile', label: 'Profile', icon: UserRound },
];

function Artwork({ kind, large = false }: { kind: string; large?: boolean }) {
  return <div className={`art art-${kind} ${large ? 'art-large' : ''}`} aria-label={`${kind} story artwork`}>
    <div className="art-grain" />
    {kind === 'midnight' && <><div className="moon" /><div className="cityline" /><div className="figure figure-one" /><div className="art-word">ECHO</div></>}
    {kind === 'ashes' && <><div className="sunset" /><div className="mountain mountain-back" /><div className="mountain mountain-front" /><div className="art-word">EDEN</div></>}
    {kind === 'redline' && <><div className="neon-ring" /><div className="art-word">REDLINE</div></>}
    <span className="art-label">LIFEVERSE ORIGINAL</span>
  </div>;
}

export default function App() {
  const [tab, setTab] = useState<Tab>('home');
  const [selected, setSelected] = useState<Story | null>(null);
  const [query, setQuery] = useState('');
  const [showSearch, setShowSearch] = useState(false);
  const filtered = stories.filter(s => `${s.title} ${s.genre}`.toLowerCase().includes(query.toLowerCase()));

  const openStory = (story: Story) => { setSelected(story); setShowSearch(false); };
  const back = () => setSelected(null);

  return <div className="app-shell">
    <header className="topbar">
      <button className="brand" onClick={() => { setSelected(null); setTab('home'); }} aria-label="LIFEVERSE home">
        <span className="brand-mark">L</span><span>LIFE<span className="accent">VERSE</span></span>
      </button>
      <div className="top-actions">
        <button className="icon-button" aria-label="Search" onClick={() => { setSelected(null); setShowSearch(v => !v); }}><Search size={19} /></button>
        <button className="icon-button notification" aria-label="Notifications"><Bell size={18} /><i /></button>
        <div className="avatar">V</div>
      </div>
    </header>

    {selected ? <main className="content detail-page">
      <button className="back-link" onClick={back}><ArrowLeft size={17} /> Back to {tab === 'worlds' ? 'Worlds' : 'Home'}</button>
      <Artwork kind={selected.art} large />
      <div className="detail-copy">
        <span className="eyebrow">{selected.tag}</span>
        <h1>{selected.title}</h1>
        <p className="genre">{selected.genre}</p>
        <p className="description">{selected.description}</p>
        <div className="detail-stats"><span><BookOpen size={16} /> {selected.chapters} chapters</span><span><Sparkles size={16} /> Multiple endings</span></div>
        <button className="primary-button" onClick={() => setTab('journey')}><Play size={17} fill="currentColor" /> {selected.id === 'redline' ? 'Coming soon' : 'View story details'} <ChevronRight size={17} /></button>
        <p className="small-note">Story preview UI · Gameplay and save system arrive in the next phases.</p>
      </div>
    </main> : <>
      {showSearch ? <main className="content search-page">
        <div className="page-heading"><span className="eyebrow">DISCOVER SOMETHING NEW</span><h1>Search <em>Worlds</em></h1><p>Find a story worth getting lost in.</p></div>
        <div className="search-field"><Search size={18} /><input value={query} onChange={e => setQuery(e.target.value)} placeholder="Search stories or genres..." autoFocus /></div>
        <div className="story-list">{filtered.map(s => <button className="search-result" key={s.id} onClick={() => openStory(s)}><Artwork kind={s.art} /><span><b>{s.title}</b><small>{s.genre}</small></span><ChevronRight size={18} /></button>)}</div>
      </main> : <main className="content">
        {tab === 'home' && <>
          <section className="welcome-row"><div><span className="eyebrow">YOUR NEXT LIFE BEGINS HERE</span><h1>Enter a world.<br /><em>Change everything.</em></h1><p>Every choice creates a different life.</p></div><div className="welcome-symbol"><Sparkles size={34} /></div></section>
          <section className="featured-section">
            <div className="section-heading"><div><span className="eyebrow">FEATURED EXPERIENCE</span><h2>Tonight's <em>story</em></h2></div><span className="live-pill"><i /> OPEN WORLD</span></div>
            <button className="featured-card" onClick={() => openStory(stories[0])}><Artwork kind="midnight" large /><div className="featured-overlay"><span className="eyebrow">LIFEVERSE ORIGINAL</span><h2>MIDNIGHT<br />ECHO</h2><p>A secret is waiting in the dark.</p><span className="explore-cta">EXPLORE STORY <ChevronRight size={16} /></span></div></button>
          </section>
          <section className="section-block"><div className="section-heading"><div><span className="eyebrow">PICK YOUR DESTINATION</span><h2>Explore <em>worlds</em></h2></div><button className="text-link" onClick={() => setTab('worlds')}>View all <ChevronRight size={15} /></button></div><div className="story-grid">{stories.slice(1).map(s => <StoryCard key={s.id} story={s} onOpen={openStory} />)}</div></section>
          <section className="quote-strip"><Flame size={19} /><span>Your decisions are the story. Your story is the world.</span></section>
        </>}
        {tab === 'worlds' && <><div className="page-heading"><span className="eyebrow">THE MULTIVERSE AWAITS</span><h1>Choose your <em>world.</em></h1><p>Different lives. Different paths. Infinite possibilities.</p></div><div className="filter-row"><span className="filter-active">All worlds</span><span>Fantasy</span><span>Romance</span><span>Mystery</span></div><div className="world-list">{stories.map(s => <button className="world-card" key={s.id} onClick={() => openStory(s)}><Artwork kind={s.art} /><div><span className="eyebrow">{s.tag}</span><h3>{s.title}</h3><p>{s.genre}</p><small>{s.chapters} chapters · Multiple endings</small></div><ChevronRight size={19} /></button>)}</div></>}
        {tab === 'journey' && <div className="empty-journey"><div className="empty-icon"><BookOpen size={30} /></div><span className="eyebrow">YOUR STORY, YOUR PATH</span><h1>Every journey<br /><em>starts somewhere.</em></h1><p>Your played stories, saved chapters and unlocked endings will appear here once the story engine is connected.</p><button className="primary-button" onClick={() => setTab('worlds')}>Discover worlds <Compass size={17} /></button></div>}
        {tab === 'profile' && <div className="profile-page"><div className="profile-hero"><div className="profile-avatar">V</div><span className="eyebrow">PLAYER PROFILE</span><h1>Traveler</h1><p>Your multiverse identity</p><div className="profile-level"><Crown size={16} /> NEW TRAVELER <span>LEVEL 01</span></div></div><div className="profile-menu"><button><UserRound /> Account details <ChevronRight /></button><button><Wallet /> Coin wallet <span className="soon">COMING LATER</span></button><button><Settings /> Preferences <ChevronRight /></button><button><LockKeyhole /> Privacy & security <ChevronRight /></button></div><p className="small-note">Profile is a visual preview. Sign-in and account settings will be connected in the authentication phase.</p></div>}
      </main>}
    </>}

    {!selected && <nav className="bottom-nav">{nav.map(item => { const Icon = item.icon; return <button key={item.id} className={tab === item.id && !showSearch ? 'nav-item active' : 'nav-item'} onClick={() => { setShowSearch(false); setQuery(''); setTab(item.id); }}><Icon size={19} strokeWidth={tab === item.id ? 2.4 : 1.8} /><span>{item.label}</span></button>; })}</nav>}
  </div>;
}

function StoryCard({ story, onOpen }: { story: Story; onOpen: (story: Story) => void }) {
  return <button className="story-card" onClick={() => onOpen(story)}><Artwork kind={story.art} /><div className="story-card-copy"><span className="eyebrow">{story.tag}</span><h3>{story.title}</h3><p>{story.genre}</p><span className="card-bottom">{story.chapters} chapters <ChevronRight size={15} /></span></div></button>;
}