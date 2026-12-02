import { Link, useSearchParams } from 'react-router-dom'
import { lazy, Suspense, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { PageSkeleton } from '@/components/loading/Skeleton'
import { loadWithTimeout } from '@/components/loading/loadWithTimeout'
import { RouteLoadFailure } from '@/components/loading/RouteError'
const LeadsMarketplacePage = lazy(() => loadWithTimeout(() => import('./LeadsMarketplacePage')).then(module => ({ default: module.LeadsMarketplacePage })).catch(() => ({ default: RouteLoadFailure })))
import { CategoryGrid } from './CategoryGrid'
import './home.css'
import { VendorSection } from './VendorSection'
import { TestimonialsSection } from './TestimonialsSection'

export function HomePage() {
  const [params] = useSearchParams()
  if (params.has('category') || params.has('city') || params.has('browse')) return <Suspense fallback={<PageSkeleton />}><LeadsMarketplacePage /></Suspense>
  return <HomeLandingPage />
}

const HERO_IMAGE = '/optimized/home/hero.webp'
const HERO_FALLBACK = '/NextLead Vendor App Promotion.png'
let loadedHeroSource: string | undefined
// Banner slides keep their image's shape, so each scales down whole on any screen.
const BANNERS = [
  { src: '/lifetime-membership-banner.png', width: 1672, height: 941, to: '/signup', label: 'Get lifetime membership for ₹499', alt: 'Get lifetime membership at ₹499. Find genuine service leads from your location and grow your business.' },
  { src: '/business-leads-banner.png', width: 1635, height: 962, to: '/?browse=1', label: 'Get quality business leads', alt: 'Get quality business leads. Grow your service business with NextLead.' },
]

function HomeLandingPage() {
  const hero = useRef<HTMLImageElement>(null)
  const [heroSource, setHeroSource] = useState(loadedHeroSource || HERO_IMAGE)
  const [heroState, setHeroState] = useState<'loading' | 'ready' | 'error'>(loadedHeroSource ? 'ready' : 'loading')
  const [attempt, setAttempt] = useState(0)
  // Slide 0 is the Premium Vendors intro; slides 1..n are the banners, which keep rotating after it.
  const [activeSlide, setActiveSlide] = useState(0)
  const touchStart = useRef<number | null>(null)
  const slides = useRef<(HTMLDivElement | null)[]>([])
  const [windowHeight, setWindowHeight] = useState<number>()
  const go = (step: number) => setActiveSlide(slide => {
    if (slide === 0) return step > 0 ? 1 : BANNERS.length
    return 1 + (slide - 1 + step + BANNERS.length) % BANNERS.length
  })

  // Auto-advance every 4s; any manual change restarts the timer.
  useEffect(() => {
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)')
    if (heroState === 'loading') return
    const timer = window.setInterval(() => {
      if (!motion.matches && !document.hidden) go(1)
    }, 4000)
    return () => window.clearInterval(timer)
  }, [heroState, activeSlide])

  // The carousel box takes the height of the slide on screen, so every slide fits without cropping.
  useLayoutEffect(() => {
    const slide = slides.current[activeSlide]
    if (!slide) return
    const update = () => setWindowHeight(slide.offsetHeight || undefined)
    update()
    const observer = new ResizeObserver(update)
    observer.observe(slide)
    return () => observer.disconnect()
  }, [activeSlide])

  useEffect(() => {
    if (heroState !== 'loading') return
    const timer = setTimeout(() => setHeroState('error'), 45000)
    return () => clearTimeout(timer)
  }, [heroState, attempt])

  useEffect(() => {
    const image = hero.current
    if (!image) return
    let cancelled = false
    const failed = () => {
      if (cancelled) return
      if (heroSource === HERO_IMAGE) setHeroSource(HERO_FALLBACK)
      else setHeroState('error')
    }
    const ready = () => {
      void image.decode().catch(() => {}).then(() => {
        if (cancelled) return
        if (!image.naturalWidth) { failed(); return }
        loadedHeroSource = heroSource
        setHeroState('ready')
      })
    }
    image.addEventListener('load', ready)
    image.addEventListener('error', failed)
    if (image.complete) {
      if (image.naturalWidth) ready()
      else void Promise.resolve().then(failed)
    }
    return () => { cancelled = true; image.removeEventListener('load', ready); image.removeEventListener('error', failed) }
  }, [heroSource, attempt])

  return <>
    {heroState === 'loading' && <PageSkeleton home />}
    <div className="next-home content-reveal" hidden={heroState === 'loading'}>
    <section className={`hero-carousel${activeSlide === 0 ? ' is-intro' : ''}`} aria-label="NextLead offers" aria-roledescription="carousel"
      onTouchStart={event => { touchStart.current = event.touches[0].clientX }}
      onTouchEnd={event => {
        if (touchStart.current === null) return
        const distance = touchStart.current - event.changedTouches[0].clientX
        if (Math.abs(distance) > 40) go(distance > 0 ? 1 : -1)
        touchStart.current = null
      }}>
    <div className="hero-carousel-window" style={{ height: windowHeight }}>
    <div className="hero-carousel-track" style={{ transform: `translateX(-${activeSlide * 100}%)` }}>
    <div ref={element => { slides.current[0] = element }} className="home-hero" role="group" aria-roledescription="slide" aria-label="Premium vendors network" inert={activeSlide !== 0}>
      <div className="home-ribbon" aria-hidden="true" />
      <div className="home-container hero-inner">
        <div className="hero-copy"><h1>Premium Vendors Network<br /><span>Get Real Leads.</span></h1><p>No spam, no cold outreach. Just qualified leads.</p>
          <div className="hero-actions"><Link className="home-button" to="/?browse=1">Explore Leads</Link><a className="watch-link" href="#how-it-works"><img src="/Icons/Play Button.svg" alt="" /><span><strong>Watch Video</strong><small>See How It Works</small></span></a></div>
        </div>
        <img key={attempt} ref={hero} className="hero-art" src={heroSource} width={1454} height={1082} alt="A vendor discovering business opportunities on the NextLead app" fetchPriority="high" decoding="async" data-state={heroState} style={heroState === 'error' ? { visibility: 'hidden' } : undefined} />
        {heroState === 'error' && <button className="hero-image-retry" onClick={() => { setHeroState('loading'); setHeroSource(HERO_IMAGE); setAttempt(value => value + 1) }}>Image unavailable. Retry image</button>}
        <div className="hero-badges">
          <span><img src="/Icons/hero-target.svg" alt="" width={25} height={25} /><b>More Leads</b></span>
          <span><img src="/Icons/hero-verified.svg" alt="" width={25} height={25} /><b>Verified Vendors</b></span>
          <span><img src="/Icons/hero-connections.svg" alt="" width={25} height={25} /><b>Real Connections</b></span>
        </div>
      </div>
    </div>
      {BANNERS.map((banner, index) => <div key={banner.src} ref={element => { slides.current[index + 1] = element }} className="hero-banner-slide" style={{ aspectRatio: `${banner.width} / ${banner.height}` }} role="group" aria-roledescription="slide" aria-label={banner.label} inert={activeSlide !== index + 1}>
        <Link to={banner.to} aria-label={banner.label}>
          <img src={banner.src} width={banner.width} height={banner.height} alt={banner.alt} draggable={false} />
        </Link>
      </div>)}
    </div>
    </div>
    <button type="button" className="hero-carousel-arrow is-prev" aria-label="Previous banner" onClick={() => go(-1)}>‹</button>
    <button type="button" className="hero-carousel-arrow is-next" aria-label="Next banner" onClick={() => go(1)}>›</button>
    <div className="hero-carousel-dots">
      {BANNERS.map((banner, index) => <button key={banner.src} type="button" aria-label={`Show banner ${index + 1}`} aria-current={index + 1 === activeSlide ? 'true' : undefined} className={index + 1 === activeSlide ? 'is-active' : ''} onClick={() => setActiveSlide(index + 1)} />)}
    </div>
    </section>
    <section id="categories" className="home-categories home-container">
      <div className="section-heading"><div><p className="home-eyebrow">Browse Categories</p><h2>Explore Leads by Category</h2><p>Find the right leads for your business needs from multiple industries.</p></div><Link to="/categories" className="home-text-link">View All Categories &rarr;</Link></div>
      <CategoryGrid />
    </section>
    <section className="home-steps" id="how-it-works"><div className="steps-ribbon" aria-hidden="true" /><div className="home-container steps-inner"><div className="steps-copy"><p className="home-eyebrow">How It Works</p><h2>Get Qualified Leads in 3 Simple Steps</h2><p>Start driving higher quality enquiries with a simple process.</p><div className="steps-grid">{[
      ['Apply & Get Onboarded', 'Create your business profile and complete our quick verification process.'],
      ['Receive Match Alerts', 'Get instant notifications of verified leads matching your services and location.'],
      ['Quote & Grow', 'Connect with clients, win more projects, and grow your business.'],
    ].map(([title, copy], index) => <div className="step" key={title}><span>{index + 1}</span><div><h3>{title}</h3><p>{copy}</p></div></div>)}</div><Link to="/signup" className="home-button">Get Started &rarr;</Link></div><img className="steps-art" width={683} height={1025} src="/optimized/home/steps.webp" alt="Business professional explaining the three simple steps" loading="lazy" /></div></section>
    <VendorSection />
    <TestimonialsSection />
    <section className="home-download home-container"><div className="download-banner"><div><h2>Ready to Grow Your Business?</h2><p>Join thousands of businesses already using NextLead to find verified vendors and get real leads.</p><Link to="/download" className="home-button">Download App</Link></div><img width={512} height={768} src="/optimized/home/dashboard.webp" alt="NextLead app and business growth dashboard" loading="lazy" /></div></section>
  </div></>
}
