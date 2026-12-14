window.GeoRouteUtils = {
    distMeters: function (a, b) {
        const R = 6371000;
        const dLat = (b[0] - a[0]) * Math.PI / 180;
        const dLon = (b[1] - a[1]) * Math.PI / 180;
        const s1 = Math.sin(dLat / 2);
        const s2 = Math.sin(dLon / 2);
        const aa = s1 * s1 + Math.cos(a[0] * Math.PI / 180) * Math.cos(b[0] * Math.PI / 180) * s2 * s2;
        return 2 * R * Math.atan2(Math.sqrt(aa), Math.sqrt(1 - aa));
    },

    bearingDeg: function (a, b) {
        const lat1 = a[0] * Math.PI / 180;
        const lat2 = b[0] * Math.PI / 180;
        const dLon = (b[1] - a[1]) * Math.PI / 180;
        const y = Math.sin(dLon) * Math.cos(lat2);
        const x = Math.cos(lat1) * Math.sin(lat2) - Math.sin(lat1) * Math.cos(lat2) * Math.cos(dLon);
        return ((Math.atan2(y, x) * 180 / Math.PI) + 360) % 360;
    },

    addDirectionArrows: function (layerGroup, coords, color) {
        if (!coords || coords.length < 2) return;
        let accumSinceArrow = 35;
        for (let i = 0; i < coords.length - 1; i++) {
            const p1 = coords[i];
            const p2 = coords[i + 1];
            const segLen = this.distMeters(p1, p2);
            if (segLen < 8) continue;
            accumSinceArrow += segLen;
            if (accumSinceArrow >= 70) {
                accumSinceArrow = 0;
                const midLat = (p1[0] + p2[0]) / 2;
                const midLon = (p1[1] + p2[1]) / 2;
                const deg = this.bearingDeg(p1, p2);
                const icon = L.divIcon({
                    className: 'route-dir-arrow',
                    html: `<div style="transform: rotate(${deg}deg); width: 16px; height: 16px; display: flex; align-items: center; justify-content: center; pointer-events: none;">
                             <svg width="13" height="13" viewBox="0 0 16 16" fill="none">
                               <path d="M8 2L13 13L8 10L3 13L8 2Z" fill="${color || '#1F382B'}" stroke="#FFFFFF" stroke-width="1.3"/>
                             </svg>
                           </div>`,
                    iconSize: [16, 16],
                    iconAnchor: [8, 8]
                });
                L.marker([midLat, midLon], { icon: icon, interactive: false }).addTo(layerGroup);
            }
        }
    },

    createAnimator: function (opts) {
        const self = this;
        const map = opts.map;
        const coords = opts.coords || [];
        const stopVertices = opts.stopVertices || [];
        const color = opts.color || '#2E4636';
        const markerColor = opts.markerColor || '#2E4636';
        let speedMultiplier = opts.speed || 1;
        const baseMetersPerSec = opts.baseMetersPerSec || 120;
        const pauseMsAtStop = opts.pauseMsAtStop ?? 350;

        const cumDist = [0];
        for (let i = 1; i < coords.length; i++) {
            cumDist.push(cumDist[i - 1] + self.distMeters(coords[i - 1], coords[i]));
        }
        const totalDist = cumDist.length > 0 ? cumDist[cumDist.length - 1] : 0;

        const trailLine = L.polyline(coords.length > 0 ? [coords[0]] : [], {
            color: color,
            weight: 5.5,
            opacity: 0.95,
            lineJoin: 'round'
        }).addTo(map);

        const movingIcon = L.divIcon({
            className: 'geo-moving-unit',
            html: `<div style="position: relative; width: 22px; height: 22px;">
                     <div style="position: absolute; inset: -4px; border-radius: 50%; background: rgba(15, 104, 86, 0.35);"></div>
                     <div style="position: relative; width: 22px; height: 22px; border-radius: 50%; background: ${markerColor}; border: 2.5px solid #FFFFFF; box-shadow: 0 2px 8px rgba(0,0,0,0.45); display: flex; align-items: center; justify-content: center; color: #FFFFFF;">
                       <i class="bi bi-navigation-fill" style="font-size: 10px;"></i>
                     </div>
                   </div>`,
            iconSize: [22, 22],
            iconAnchor: [11, 11]
        });

        const movingMarker = coords.length > 0
            ? L.marker(coords[0], { icon: movingIcon, zIndexOffset: 2500 }).addTo(map)
            : null;

        let curDist = 0;
        let lastFrameTs = null;
        let pauseRemainingMs = 0;
        let nextStopIdx = 0;
        let playing = false;
        let rafId = null;

        function positionAtDist(d) {
            if (coords.length === 0) return { latlng: null, vertexIdx: 0, partial: [] };
            if (d <= 0) return { latlng: coords[0], vertexIdx: 0, partial: [coords[0]] };
            if (d >= totalDist) return { latlng: coords[coords.length - 1], vertexIdx: coords.length - 1, partial: coords.slice() };

            let idx = 0;
            while (idx < cumDist.length - 2 && cumDist[idx + 1] < d) {
                idx++;
            }
            const segLen = cumDist[idx + 1] - cumDist[idx];
            const ratio = segLen > 0 ? (d - cumDist[idx]) / segLen : 0;
            const lat = coords[idx][0] + ratio * (coords[idx + 1][0] - coords[idx][0]);
            const lon = coords[idx][1] + ratio * (coords[idx + 1][1] - coords[idx][1]);
            const partial = coords.slice(0, idx + 1);
            partial.push([lat, lon]);
            return { latlng: [lat, lon], vertexIdx: idx, ratio: ratio, partial: partial };
        }

        function renderCurrent() {
            const st = positionAtDist(curDist);
            if (!st.latlng) return;
            if (movingMarker) movingMarker.setLatLng(st.latlng);
            trailLine.setLatLngs(st.partial);
            if (opts.onProgress) {
                opts.onProgress(totalDist > 0 ? curDist / totalDist : 1, st.vertexIdx, curDist);
            }
        }

        function step(ts) {
            if (!playing) return;
            if (lastFrameTs == null) lastFrameTs = ts;
            const dtMs = Math.min(80, ts - lastFrameTs);
            lastFrameTs = ts;

            if (pauseRemainingMs > 0) {
                pauseRemainingMs -= dtMs;
                rafId = requestAnimationFrame(step);
                return;
            }

            const prevDist = curDist;
            curDist = Math.min(totalDist, curDist + (baseMetersPerSec * speedMultiplier * (dtMs / 1000)));

            // Detectar cruce de parada para pausa breve punto a punto
            while (nextStopIdx < stopVertices.length) {
                const sv = stopVertices[nextStopIdx];
                const stopD = cumDist[Math.min(sv, cumDist.length - 1)] ?? totalDist;
                if (curDist >= stopD && prevDist < stopD) {
                    curDist = stopD;
                    renderCurrent();
                    if (opts.onStopReached) opts.onStopReached(nextStopIdx);
                    nextStopIdx++;
                    if (pauseMsAtStop > 0 && curDist < totalDist) {
                        pauseRemainingMs = pauseMsAtStop / Math.max(1, speedMultiplier * 0.75);
                        rafId = requestAnimationFrame(step);
                        return;
                    }
                } else if (curDist >= stopD) {
                    nextStopIdx++;
                } else {
                    break;
                }
            }

            renderCurrent();

            if (curDist >= totalDist) {
                playing = false;
                if (opts.onFinished) opts.onFinished();
                return;
            }
            rafId = requestAnimationFrame(step);
        }

        return {
            play: function () {
                if (coords.length < 2) return;
                if (curDist >= totalDist) {
                    curDist = 0;
                    nextStopIdx = 0;
                }
                playing = true;
                lastFrameTs = null;
                rafId = requestAnimationFrame(step);
            },
            pause: function () {
                playing = false;
                if (rafId) cancelAnimationFrame(rafId);
                rafId = null;
            },
            replay: function () {
                this.pause();
                curDist = 0;
                nextStopIdx = 0;
                pauseRemainingMs = 0;
                renderCurrent();
                this.play();
            },
            setSpeed: function (mult) {
                speedMultiplier = parseFloat(mult) || 1;
            },
            seekRatio: function (r) {
                curDist = Math.max(0, Math.min(1, r)) * totalDist;
                nextStopIdx = 0;
                while (nextStopIdx < stopVertices.length && (cumDist[stopVertices[nextStopIdx]] ?? 0) <= curDist) {
                    nextStopIdx++;
                }
                pauseRemainingMs = 0;
                renderCurrent();
            },
            seekVertex: function (vIdx) {
                const clamped = Math.max(0, Math.min(cumDist.length - 1, vIdx));
                curDist = cumDist[clamped] || 0;
                nextStopIdx = 0;
                while (nextStopIdx < stopVertices.length && stopVertices[nextStopIdx] <= clamped) {
                    nextStopIdx++;
                }
                pauseRemainingMs = 0;
                renderCurrent();
            },
            destroy: function () {
                this.pause();
                if (trailLine && map.hasLayer(trailLine)) map.removeLayer(trailLine);
                if (movingMarker && map.hasLayer(movingMarker)) map.removeLayer(movingMarker);
            },
            isPlaying: function () { return playing; }
        };
    }
};

window.GeoModal = {
    _open: function ({ title, message, type, confirmMode }) {
        return new Promise((resolve) => {
            const el = document.getElementById('geoGlobalModal');
            if (!el || typeof bootstrap === 'undefined') {
                resolve(true);
                return;
            }

            const header = document.getElementById('geoModalHeader');
            const titleEl = document.getElementById('geoModalTitle');
            const bodyEl = document.getElementById('geoModalBody');
            const cancelBtn = document.getElementById('geoModalCancelBtn');
            const okBtn = document.getElementById('geoModalOkBtn');

            const palette = {
                success: { bg: '#0D8258', icon: 'bi-check-circle-fill' },
                warning: { bg: '#D97706', icon: 'bi-exclamation-triangle-fill' },
                danger: { bg: '#DC2626', icon: 'bi-x-octagon-fill' },
                confirm: { bg: '#2E4636', icon: 'bi-question-circle-fill' },
                info: { bg: '#2E4636', icon: 'bi-info-circle-fill' }
            };
            const theme = palette[type] || palette.info;

            header.style.backgroundColor = theme.bg;
            okBtn.style.backgroundColor = theme.bg;
            okBtn.innerText = confirmMode ? 'Confirmar' : 'Aceptar';
            titleEl.innerHTML = `<i class="bi ${theme.icon}"></i> <span>${title}</span>`;
            bodyEl.innerText = message || '';

            if (confirmMode) {
                cancelBtn.classList.remove('d-none');
            } else {
                cancelBtn.classList.add('d-none');
            }

            const modal = bootstrap.Modal.getOrCreateInstance(el);
            let settled = false;

            const cleanup = () => {
                okBtn.removeEventListener('click', onOk);
                cancelBtn.removeEventListener('click', onCancel);
                el.removeEventListener('hidden.bs.modal', onHidden);
            };
            const onOk = () => {
                if (settled) return;
                settled = true;
                cleanup();
                modal.hide();
                resolve(true);
            };
            const onCancel = () => {
                if (settled) return;
                settled = true;
                cleanup();
                modal.hide();
                resolve(false);
            };
            const onHidden = () => {
                if (settled) return;
                settled = true;
                cleanup();
                resolve(false);
            };

            okBtn.addEventListener('click', onOk);
            cancelBtn.addEventListener('click', onCancel);
            el.addEventListener('hidden.bs.modal', onHidden);
            modal.show();
        });
    },
    show: function (message, title = 'Aviso del Sistema', type = 'info') {
        return this._open({ title, message, type, confirmMode: false });
    },
    confirm: function (message, title = 'Confirmar Operación', type = 'confirm') {
        return this._open({ title, message, type, confirmMode: true });
    }
};
