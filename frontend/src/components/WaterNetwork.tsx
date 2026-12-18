import { useEffect, useRef, useState } from 'react'
import * as THREE from 'three'
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'

gsap.registerPlugin(ScrollTrigger)

export default function WaterNetwork({ compact = false }: { compact?: boolean }) {
  const host = useRef<HTMLDivElement>(null)
  const [fallback, setFallback] = useState(false)
  useEffect(() => {
    const element = host.current
    if (!element) return
    let renderer: THREE.WebGLRenderer
    try { renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, powerPreference: 'low-power' }) }
    catch { setFallback(true); return }
    renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.6))
    renderer.setClearColor(0x000000, 0)
    renderer.outputColorSpace = THREE.SRGBColorSpace
    renderer.toneMapping = THREE.ACESFilmicToneMapping
    renderer.toneMappingExposure = 0.95
    renderer.shadowMap.enabled = true
    renderer.shadowMap.type = THREE.PCFShadowMap
    element.appendChild(renderer.domElement)
    const scene = new THREE.Scene()
    const environment = new RoomEnvironment()
    const pmrem = new THREE.PMREMGenerator(renderer)
    const environmentMap = pmrem.fromScene(environment, 0.04)
    scene.environment = environmentMap.texture
    const camera = new THREE.PerspectiveCamera(33, 1, 0.1, 100)
    camera.position.set(10, 10.5, 14.5)
    camera.lookAt(0, 0.5, 0)
    const ambient = new THREE.HemisphereLight(0xffffff, 0xc8d6df, 2.2)
    scene.add(ambient)
    const key = new THREE.DirectionalLight(0xffffff, 2.6)
    key.position.set(-3, 10, 5)
    key.castShadow = true
    key.shadow.mapSize.set(1024, 1024)
    key.shadow.camera.left = -8; key.shadow.camera.right = 8
    key.shadow.camera.top = 8; key.shadow.camera.bottom = -8
    key.shadow.normalBias = 0.03
    scene.add(key)
    const rim = new THREE.DirectionalLight(0x9ad9ff, 1.4)
    rim.position.set(5, 4, -6); scene.add(rim)
    const root = new THREE.Group()
    root.rotation.y = -0.15
    scene.add(root)
    const materials = {
      blue: new THREE.MeshStandardMaterial({ color: 0x0582ca, roughness: 0.26, metalness: 0.65 }),
      sky: new THREE.MeshStandardMaterial({ color: 0x00a6fb, roughness: 0.2, metalness: 0.45 }),
      silver: new THREE.MeshStandardMaterial({ color: 0xd9e2e8, roughness: 0.24, metalness: 0.88 }),
      white: new THREE.MeshStandardMaterial({ color: 0xf0f4f7, roughness: 0.37, metalness: 0.45 }),
      ink: new THREE.MeshStandardMaterial({ color: 0x003554, roughness: 0.42, metalness: 0.55 }),
      water: new THREE.MeshPhysicalMaterial({ color: 0x00a6fb, roughness: 0.12, metalness: 0.1, transparent: true, opacity: 0.75 }),
      glass: new THREE.MeshPhysicalMaterial({ color: 0xb4e6ff, transparent: true, opacity: 0.27, roughness: 0.08, side: THREE.DoubleSide, depthWrite: false }),
      amber: new THREE.MeshStandardMaterial({ color: 0xe5b066, roughness: 0.32, metalness: 0.65 }),
    }
    type Piece = { group: THREE.Group; target: THREE.Vector3; offset: THREE.Vector3; start: number }
    const pieces: Piece[] = []
    const addPart = (target: THREE.Vector3, start: number, offset = new THREE.Vector3(0, 2, 0)) => {
      const group = new THREE.Group()
      group.position.copy(target)
      root.add(group)
      pieces.push({ group, target, offset, start })
      return group
    }
    const mesh = (geometry: THREE.BufferGeometry, material: THREE.Material, group: THREE.Object3D, position = new THREE.Vector3()) => {
      const object = new THREE.Mesh(geometry, material)
      object.position.copy(position); object.castShadow = true; object.receiveShadow = true
      group.add(object); return object
    }
    const cylinder = (radius: number, height: number, material: THREE.Material, group: THREE.Object3D, y = 0) => mesh(new THREE.CylinderGeometry(radius, radius, height, 40), material, group, new THREE.Vector3(0, y, 0))
    const base = mesh(new RoundedBoxGeometry(8.4, 0.24, 6.4, 4, 0.18), materials.white, root, new THREE.Vector3(0, -0.45, 0))
    base.castShadow = false
    mesh(new RoundedBoxGeometry(8.7, 0.08, 6.7, 4, 0.1), materials.silver, root, new THREE.Vector3(0, -0.62, 0))
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(100, 100), new THREE.ShadowMaterial({ opacity: 0.13 }))
    floor.rotation.x = -Math.PI / 2; floor.position.y = -0.68; floor.receiveShadow = true; scene.add(floor)

    const ring = (radius: number, y: number, group: THREE.Object3D, material = materials.silver) => {
      const torus = mesh(new THREE.TorusGeometry(radius, 0.055, 10, 48), material, group, new THREE.Vector3(0, y, 0))
      torus.rotation.x = Math.PI / 2
    }
    const flange = (group: THREE.Object3D, radius: number, y: number) => {
      cylinder(radius, 0.075, materials.silver, group, y)
      for (let i = 0; i < 8; i++) {
        const a = i / 8 * Math.PI * 2
        mesh(new THREE.CylinderGeometry(0.032, 0.032, 0.1, 6), materials.ink, group, new THREE.Vector3(Math.cos(a) * radius * 0.77, y + 0.04, Math.sin(a) * radius * 0.77))
      }
    }

    const tank = addPart(new THREE.Vector3(-2.5, 0, -1.55), 0.02, new THREE.Vector3(-0.45, 0.8, -0.25))
    cylinder(0.82, 0.16, materials.silver, tank, 0)
    cylinder(0.72, 1.4, materials.glass, tank, 0.83)
    cylinder(0.66, 0.93, materials.water, tank, 0.59)
    cylinder(0.76, 0.16, materials.white, tank, 1.62)
    ring(0.76, 1.68, tank); ring(0.76, 0.14, tank)
    cylinder(0.12, 0.28, materials.silver, tank, 1.82)
    for (let i = 0; i < 4; i++) {
      const a = i * Math.PI / 2
      mesh(new THREE.CylinderGeometry(0.035, 0.035, 1.5, 8), materials.silver, tank, new THREE.Vector3(Math.cos(a) * 0.75, 0.83, Math.sin(a) * 0.75))
    }

    for (let i = 0; i < 2; i++) {
      const filter = addPart(new THREE.Vector3(-0.25 + i * 1.4, 0, -1.65), 0.24 + i * 0.08, new THREE.Vector3(0, 1.8 + i * 0.4, -0.8))
      cylinder(0.46, 1.9, materials.white, filter, 0.95)
      mesh(new THREE.SphereGeometry(0.46, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), materials.silver, filter, new THREE.Vector3(0, 1.9, 0))
      for (const y of [0.12, 0.4, 1.48, 1.8]) ring(0.47, y, filter, y === 0.4 || y === 1.48 ? materials.blue : materials.silver)
      cylinder(0.13, 0.35, materials.blue, filter, 2.24)
      const gauge = mesh(new THREE.CylinderGeometry(0.18, 0.18, 0.1, 32), materials.ink, filter, new THREE.Vector3(0, 1.3, 0.49))
      gauge.rotation.x = Math.PI / 2
      const face = mesh(new THREE.CircleGeometry(0.145, 32), materials.white, filter, new THREE.Vector3(0, 1.3, 0.55))
      face.rotation.z = -0.5
      mesh(new THREE.BoxGeometry(0.018, 0.12, 0.01), materials.blue, filter, new THREE.Vector3(0.03, 1.33, 0.56)).rotation.z = -0.65
    }

    const reservoir = addPart(new THREE.Vector3(2.7, 0, -1.65), 0.48, new THREE.Vector3(1.25, 1, 0))
    cylinder(0.66, 0.12, materials.silver, reservoir, 0)
    cylinder(0.59, 1.2, materials.blue, reservoir, 0.65)
    cylinder(0.61, 0.14, materials.silver, reservoir, 1.31)
    ring(0.61, 0.16, reservoir); ring(0.61, 1.2, reservoir)
    mesh(new THREE.SphereGeometry(0.59, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), materials.blue, reservoir, new THREE.Vector3(0, 1.36, 0)).scale.y = 0.3

    const flowMaterial = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      uniforms: { uPhase: { value: 0 } },
      vertexShader: `varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
      fragmentShader: `uniform float uPhase; varying vec2 vUv; void main() { float d = abs(fract(vUv.x - uPhase + 0.5) - 0.5); float stripe = 1.0 - smoothstep(0.035, 0.13, d); gl_FragColor = vec4(0.66, 0.91, 1.0, stripe * 0.88); }`,
    })
    const flowPipes: { mesh: THREE.Mesh; start: number; order: number }[] = []
    let pipeOrder = 0
    const pipe = (coordinates: number[][], start: number, color: THREE.Material = materials.sky, radius = 0.13) => {
      const points = coordinates.map(p => new THREE.Vector3(...p as [number, number, number]))
      const curve = new THREE.CatmullRomCurve3(points, false, 'centripetal')
      const center = new THREE.Vector3()
      const group = addPart(center, start, new THREE.Vector3(0, 0.7 + start * 1.2, (start > 0.5 ? 1 : -1) * 0.7))
      mesh(new THREE.TubeGeometry(curve, 90, radius, 16, false), color, group)
      const flowGeometry = new THREE.TubeGeometry(curve, 90, radius * 1.035, 8, false)
      const uv = flowGeometry.getAttribute('uv') as THREE.BufferAttribute
      for (let i = 0; i < uv.count; i++) uv.setX(i, (uv.getX(i) + pipeOrder * 0.17) % 1)
      const flowMesh = new THREE.Mesh(flowGeometry, flowMaterial)
      flowMesh.visible = false
      group.add(flowMesh)
      flowPipes.push({ mesh: flowMesh, start, order: pipeOrder++ })
      for (const t of [0.06, 0.48, 0.94]) {
        const collar = new THREE.Group()
        collar.position.copy(curve.getPointAt(t))
        collar.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), curve.getTangentAt(t))
        cylinder(radius * 1.35, 0.15, materials.silver, collar)
        flange(collar, radius * 1.75, 0)
        group.add(collar)
      }
      return group
    }
    pipe([[-2.5, 0.65, -1.55], [-2.5, 0.65, -0.7], [-2.5, 0.5, 0.3], [-1.85, 0.45, 0.65], [-0.25, 0.45, 0.65], [-0.25, 0.6, -0.6], [-0.25, 0.8, -1.65]], 0.14)
    pipe([[-0.25, 2.42, -1.65], [-0.25, 2.7, -1.65], [0.05, 2.85, -1.65], [0.85, 2.85, -1.65], [1.15, 2.7, -1.65], [1.15, 2.42, -1.65]], 0.4, materials.blue)
    pipe([[1.15, 0.6, -1.65], [1.15, 0.6, -0.65], [1.6, 0.5, -0.25], [2.2, 0.5, -0.25], [2.7, 0.65, -0.65], [2.7, 0.8, -1.65]], 0.52)
    pipe([[2.7, 0.6, -1.65], [3.55, 0.6, -1.65], [3.55, 0.45, -0.75], [3.55, 0.4, 1], [3.1, 0.4, 1.35], [0, 0.4, 1.35], [-2.9, 0.4, 1.35], [-3.55, 0.4, 1], [-3.55, 0.4, -0.25]], 0.62, materials.blue, 0.16)

    for (let i = 0; i < 3; i++) {
      const x = -2.45 + i * 2.4
      pipe([[x, 0.4, 1.35], [x, 0.4, 1.9], [x, 0.3, 2.5]], 0.69 + i * 0.05, materials.sky, 0.095)
      const zone = addPart(new THREE.Vector3(x, 0, 2.5), 0.74 + i * 0.06, new THREE.Vector3((i - 1) * 1.5, 0.8, 1.6))
      mesh(new RoundedBoxGeometry(1.25, 0.12, 0.7, 3, 0.08), materials.silver, zone, new THREE.Vector3(0, -0.2, 0))
      for (let j = 0; j < 3; j++) {
        const h = [0.45, 0.72, 0.36][(i + j) % 3]
        mesh(new RoundedBoxGeometry(0.24, h, 0.3, 2, 0.02), materials.white, zone, new THREE.Vector3((j - 1) * 0.36, h / 2 - 0.12, 0))
        for (let k = 0; k < 2; k++) mesh(new THREE.BoxGeometry(0.06, 0.07, 0.014), materials.blue, zone, new THREE.Vector3((j - 1) * 0.36 + (k - 0.5) * 0.11, h / 2, 0.157))
      }
    }
    const valve = addPart(new THREE.Vector3(1.9, 0.55, 1.35), 0.65, new THREE.Vector3(0.5, 1.7, 0.5))
    cylinder(0.06, 0.4, materials.silver, valve, 0.15)
    ring(0.27, 0.4, valve, materials.amber)
    for (let i = 0; i < 3; i++) mesh(new THREE.BoxGeometry(0.5, 0.035, 0.035), materials.amber, valve, new THREE.Vector3(0, 0.4, 0)).rotation.y = i * Math.PI / 3
    const bolts = [[-3.95, -2.95], [3.95, -2.95], [-3.95, 2.95], [3.95, 2.95]]
    bolts.forEach(([x, z]) => mesh(new THREE.CylinderGeometry(0.055, 0.055, 0.04, 6), materials.silver, root, new THREE.Vector3(x, -0.3, z)))
    const motion = { progress: compact ? 1 : 0.2 }
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)')
    const device = navigator as Navigator & { deviceMemory?: number }
    const lowPower = (navigator.hardwareConcurrency > 0 && navigator.hardwareConcurrency <= 4) || (device.deviceMemory !== undefined && device.deviceMemory <= 4)
    const flowAllowed = !reduced.matches && !lowPower
    let tween: gsap.core.Tween | undefined
    let frame = 0
    let visible = true
    const apply = (progress: number) => {
      pieces.forEach(({ group, target, offset, start }) => {
        const value = THREE.MathUtils.clamp((progress - start * 0.72) / 0.36, 0, 1)
        const eased = 1 - Math.pow(1 - value, 3)
        group.position.copy(target).addScaledVector(offset, 1 - eased)
        group.rotation.y = (1 - eased) * (start > 0.6 ? -0.14 : 0.1)
      })
      // Flow gates use the same completion threshold as the corresponding assembled pipe.
      // Branch gates are staggered so the main line fills first, then each neighborhood.
      flowPipes.forEach(({ mesh: flow, start, order }) => {
        const assembledAt = start * 0.72 + 0.36
        const branchIndex = order >= 4 ? order - 4 : -1
        const routeGate = branchIndex >= 0 ? 0.84 + branchIndex * 0.045 : assembledAt
        const gate = Math.max(assembledAt, routeGate)
        flow.visible = flowAllowed && progress >= gate
      })
      flowMaterial.uniforms.uPhase.value = (progress * 2.4) % 1
      // A quiet level rise follows the same scroll progress as the source and reservoir builds.
      const sourceWater = tank.children[2] as THREE.Mesh
      const sourceFill = THREE.MathUtils.clamp((progress - 0.12) / 0.25, 0, 1)
      sourceWater.scale.y = 0.38 + sourceFill * 0.62
      sourceWater.position.y = 0.59 - 0.93 * (1 - sourceWater.scale.y) / 2
      const reservoirBody = reservoir.children[1] as THREE.Mesh
      const reservoirFill = THREE.MathUtils.clamp((progress - 0.58) / 0.22, 0, 1)
      reservoirBody.scale.y = 0.72 + reservoirFill * 0.28
      reservoirBody.position.y = 0.65 - 0.6 * (1 - reservoirBody.scale.y) / 2
      root.rotation.y = -0.25 + progress * 0.35
    }
    const setupMotion = () => {
      tween?.scrollTrigger?.kill(); tween?.kill()
      if (compact || reduced.matches) { motion.progress = 1; apply(1); renderer.render(scene, camera); return }
      motion.progress = 0.16
      tween = gsap.to(motion, { progress: 1, ease: 'none', scrollTrigger: { trigger: '#network-story', start: 'top top', end: 'bottom bottom', scrub: 0.8 }, onUpdate: () => { apply(motion.progress) } })
    }
    const resize = () => {
      const { width, height } = element.getBoundingClientRect()
      if (!width || !height) return
      renderer.setSize(width, height)
      camera.aspect = width / height
      camera.position.set(10, 10.5, 14.5).multiplyScalar(width < 500 ? 1.1 : 1)
      camera.updateProjectionMatrix()
      renderer.render(scene, camera)
    }
    const observer = new ResizeObserver(resize); observer.observe(element)
    const intersection = new IntersectionObserver(([entry]) => { visible = entry.isIntersecting }, { rootMargin: '100px' })
    intersection.observe(element)
    const contextLost = (event: Event) => { event.preventDefault(); setFallback(true) }
    renderer.domElement.addEventListener('webglcontextlost', contextLost)
    const render = () => {
      frame = requestAnimationFrame(render)
      if (!visible || document.hidden) return
      apply(reduced.matches ? 1 : motion.progress)
      renderer.render(scene, camera)
    }
    setupMotion(); resize(); frame = requestAnimationFrame(render)
    reduced.addEventListener('change', setupMotion)
    return () => {
      cancelAnimationFrame(frame)
      tween?.scrollTrigger?.kill(); tween?.kill()
      observer.disconnect(); intersection.disconnect(); reduced.removeEventListener('change', setupMotion)
      renderer.domElement.removeEventListener('webglcontextlost', contextLost)
      scene.traverse(object => { if (object instanceof THREE.Mesh) { object.geometry.dispose(); if (Array.isArray(object.material)) object.material.forEach(m => m.dispose()); else if (object.material !== flowMaterial) object.material.dispose() } })
      flowMaterial.dispose()
      environmentMap.dispose(); environment.dispose(); pmrem.dispose(); renderer.dispose()
      element.replaceChildren()
    }
  }, [compact])
  return <div className={`water-network ${fallback ? 'network-fallback' : ''}`} role="img" aria-label="A three-dimensional water system with a source tank, treatment filters, blue supply pipes, valves, and three neighbourhoods, assembled by scrolling.">
    <div ref={host} className="network-canvas" />
    {fallback && <svg className="fallback-diagram" viewBox="0 0 640 420" aria-hidden="true"><g fill="none" stroke="#0582ca" strokeWidth="16" strokeLinejoin="round"><path d="M110 135v135h420V135M270 135v135M110 270v75M320 270v75M530 270v75"/><path d="M110 135h160M270 135h260" stroke="#a1d8f2"/></g>{[110,270,530].map((x,i)=><g key={x}><rect x={x-45} y="70" width="90" height="115" rx="24" fill="#ecf5f9" stroke="#7fb9d4" strokeWidth="3"/><path d={`M${x-35} 160h70v-35h-70z`} fill="#00a6fb"/><text x={x} y="210" textAnchor="middle" fill="#003554" fontSize="17">{['Source','Treatment','Reservoir'][i]}</text></g>)}{[110,320,530].map(x=><g key={x}><rect x={x-45} y="345" width="28" height="40" rx="3" fill="#d0dde5"/><rect x={x-10} y="330" width="28" height="55" rx="3" fill="#b5d4e3"/><rect x={x+25} y="350" width="28" height="35" rx="3" fill="#d0dde5"/></g>)}</svg>}
  </div>
}
