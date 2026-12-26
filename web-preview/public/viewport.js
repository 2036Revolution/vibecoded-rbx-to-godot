import * as THREE from "./three.module.js";
import { buildPreviewGeometry } from "./preview-geometry.mjs";

let activeCleanup = null;

export function show3DPreview(canvas, model) {
  if (activeCleanup) activeCleanup();
  const { parts, approximateCount } = buildPreviewGeometry(model);
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x111821);
  scene.add(new THREE.GridHelper(200, 100, 0x3c4b5d, 0x263342));
  scene.add(new THREE.AxesHelper(4));

  const camera = new THREE.PerspectiveCamera(55, 1, 0.1, 10000);
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false });
  } catch (error) {
    document.querySelector("#viewport-status").textContent = "WebGL is unavailable in this browser.";
    console.warn("3D preview unavailable:", error);
    return () => {};
  }
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  scene.add(new THREE.HemisphereLight(0xffffff, 0x46566a, 2.0));
  const key = new THREE.DirectionalLight(0xffffff, 2.0);
  key.position.set(30, 50, 30);
  scene.add(key);

  const target = new THREE.Vector3();
  const objectGroup = new THREE.Group();
  scene.add(objectGroup);
  const geometries = new Map();
  const buckets = new Map();
  const materials = [];
  function geometryFor(type) {
    if (geometries.has(type)) return geometries.get(type);
    let geometry;
    if (type === "sphere") {
      geometry = new THREE.SphereGeometry(0.5, 20, 14);
    } else if (type === "cylinder") {
      geometry = new THREE.CylinderGeometry(0.5, 0.5, 1, 20, 1);
      geometry.rotateZ(Math.PI / 2);
    } else if (type === "wedge") {
      geometry = new THREE.BoxGeometry(1, 1, 1);
      const positions = geometry.attributes.position;
      for (let index = 0; index < positions.count; index++) {
        if (positions.getZ(index) < 0 && positions.getY(index) > 0) positions.setY(index, -0.5);
      }
      geometry.computeVertexNormals();
    } else {
      geometry = new THREE.BoxGeometry(1, 1, 1);
    }
    geometries.set(type, geometry);
    return geometry;
  }

  for (const part of parts) {
    const opacity = Math.round(part.opacity * 10) / 10;
    const geometryType = part.geometryType || "box";
    const bucketKey = opacity + "|" + geometryType;
    if (!buckets.has(bucketKey)) buckets.set(bucketKey, { opacity, geometryType, entries: [] });
    const orientation = part.orientation;
    const rotationMatrix = new THREE.Matrix4().set(
      orientation[0], orientation[1], orientation[2], 0,
      orientation[3], orientation[4], orientation[5], 0,
      orientation[6], orientation[7], orientation[8], 0,
      0, 0, 0, 1
    );
    const quaternion = new THREE.Quaternion().setFromRotationMatrix(rotationMatrix);
    const matrix = new THREE.Matrix4().compose(
      new THREE.Vector3(part.position.X, part.position.Y, part.position.Z),
      quaternion,
      new THREE.Vector3(part.size.X, part.size.Y, part.size.Z)
    );
    buckets.get(bucketKey).entries.push({
      matrix,
      color: new THREE.Color().setRGB(part.color.R, part.color.G, part.color.B, THREE.SRGBColorSpace)
    });
  }

  for (const { opacity, geometryType, entries } of buckets.values()) {
    const material = new THREE.MeshStandardMaterial({
      color: 0xffffff,
      vertexColors: true,
      transparent: opacity < 1,
      opacity,
      roughness: 0.82,
      metalness: 0
    });
    materials.push(material);
    const mesh = new THREE.InstancedMesh(geometryFor(geometryType), material, entries.length);
    for (let index = 0; index < entries.length; index++) {
      mesh.setMatrixAt(index, entries[index].matrix);
      mesh.setColorAt(index, entries[index].color);
    }
    mesh.instanceMatrix.needsUpdate = true;
    if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
    mesh.computeBoundingBox();
    objectGroup.add(mesh);
  }

  objectGroup.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(objectGroup);
  if (!bounds.isEmpty()) {
    bounds.getCenter(target);
    const size = bounds.getSize(new THREE.Vector3());
    const radius = Math.max(size.length() * 1.25, 12);
    camera.position.copy(target).add(new THREE.Vector3(radius, radius * 0.72, radius));
  } else {
    camera.position.set(22, 18, 22);
  }

  let theta = Math.PI / 4;
  let phi = Math.PI / 3.1;
  let distance = camera.position.distanceTo(target);
  let dragging = false;
  let lastX = 0;
  let lastY = 0;

  function render() {
    const sinPhi = Math.sin(phi);
    camera.position.set(
      target.x + distance * sinPhi * Math.sin(theta),
      target.y + distance * Math.cos(phi),
      target.z + distance * sinPhi * Math.cos(theta)
    );
    camera.lookAt(target);
    const width = Math.max(1, canvas.clientWidth);
    const height = Math.max(1, canvas.clientHeight);
    renderer.setSize(width, height, false);
    camera.aspect = width / height;
    camera.updateProjectionMatrix();
    renderer.render(scene, camera);
  }
  function pointerDown(event) {
    dragging = true;
    lastX = event.clientX;
    lastY = event.clientY;
    canvas.setPointerCapture(event.pointerId);
  }
  function pointerMove(event) {
    if (!dragging) return;
    theta -= (event.clientX - lastX) * 0.008;
    phi = Math.max(0.08, Math.min(Math.PI - 0.08, phi + (event.clientY - lastY) * 0.008));
    lastX = event.clientX;
    lastY = event.clientY;
    render();
  }
  function pointerUp() { dragging = false; }
  function wheel(event) {
    event.preventDefault();
    distance = Math.max(3, Math.min(5000, distance * Math.exp(event.deltaY * 0.001)));
    render();
  }
  function resize() { render(); }

  canvas.addEventListener("pointerdown", pointerDown);
  canvas.addEventListener("pointermove", pointerMove);
  canvas.addEventListener("pointerup", pointerUp);
  canvas.addEventListener("pointercancel", pointerUp);
  canvas.addEventListener("wheel", wheel, { passive: false });
  window.addEventListener("resize", resize);
  render();

  const status = document.querySelector("#viewport-status");
  status.textContent = parts.length.toLocaleString() + " parts shown" + (approximateCount ? " · " + approximateCount.toLocaleString() + " approximate boxes" : "");
  if (!parts.length) status.textContent = "No supported 3D parts found in this model.";

  activeCleanup = () => {
    canvas.removeEventListener("pointerdown", pointerDown);
    canvas.removeEventListener("pointermove", pointerMove);
    canvas.removeEventListener("pointerup", pointerUp);
    canvas.removeEventListener("pointercancel", pointerUp);
    canvas.removeEventListener("wheel", wheel);
    window.removeEventListener("resize", resize);
    for (const material of materials) material.dispose();
    for (const geometry of geometries.values()) geometry.dispose();
    renderer.dispose();
    scene.clear();
    activeCleanup = null;
  };
  return activeCleanup;
}
