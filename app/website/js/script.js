// Easter egg: VTEC engagement status
function vtecStatus() {
    const rpm = Math.floor(Math.random() * 3000) + 4000;
    if (rpm >= 5800) {
        alert(`Current RPM: ${rpm}\n\nVTEC kicked in, bro.`);
    } else {
        alert(`Current RPM: ${rpm}\n\nNot yet. Keep your foot down. VTEC kicks in at 5800.`);
    }
}

// Scroll to Wild Facts
function scrollToFacts() {
    document.getElementById('facts').scrollIntoView({ behavior: 'smooth' });
}

// Smooth scroll for nav links
document.addEventListener('DOMContentLoaded', function () {
    console.log('🚗 Honda Fit GE8 — tiny car, massive personality');
    console.log('🪑 Magic Seat status: engaged (Tall Mode, obviously)');
    console.log('⛽ Fun fact: your fuel tank is literally under your seat right now');
    console.log('⚡ VTEC kicks in at 5800rpm. You will know when it happens.');
    console.log('🏁 Magic Seat Racing Team — ST-5 endurance build — lap 1 of many');

    const navLinks = document.querySelectorAll('.nav-link');
    navLinks.forEach(link => {
        link.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.getElementById(this.getAttribute('href').substring(1));
            if (target) target.scrollIntoView({ behavior: 'smooth' });
        });
    });

    // Easter egg: clicking the Honda H badge in the navbar 5 times
    let hClicks = 0;
    const hBadge = document.querySelector('.honda-h');
    if (hBadge) {
        hBadge.style.cursor = 'pointer';
        hBadge.addEventListener('click', function () {
            hClicks++;
            if (hClicks === 5) {
                hClicks = 0;
                alert('🏎️ You found the secret badge!\n\nFun fact: the Honda Fit was originally called the "Honda Logo" in some markets. The Logo. They named a car "Logo".');
            }
        });
    }

    // Easter egg: Konami code on the race car caption reveals the build sheet
    const konami = ['ArrowUp','ArrowUp','ArrowDown','ArrowDown','ArrowLeft','ArrowRight','ArrowLeft','ArrowRight','b','a'];
    let konamiIndex = 0;
    document.addEventListener('keydown', function (e) {
        if (e.key === konami[konamiIndex]) {
            konamiIndex++;
            if (konamiIndex === konami.length) {
                konamiIndex = 0;
                alert(
                    '🔧 MAGIC SEAT RACING — FULL BUILD SHEET\n\n' +
                    'Engine:      1.5L i-VTEC L15A7 (stock, surprisingly)\n' +
                    'Intake:      Short-ram, K&N filter\n' +
                    'Exhaust:     Skunk2 cat-back\n' +
                    'ECU:         Hondata FlashPro\n' +
                    'Suspension:  KW V3 coilovers, -2° camber\n' +
                    'Brakes:      Endless N35S pads, Stoptech rotors\n' +
                    'Wheels:      Enkei RPF1 15x7 ET35\n' +
                    'Cage:        Spoon Sports half-cage\n' +
                    'Seat:        Recaro SR-7 (Magic Seat removed. Tragically.)\n' +
                    'Weight:      978 kg stripped\n\n' +
                    'Lap time Suzuka East: somehow respectable'
                );
            }
        } else {
            konamiIndex = 0;
        }
    });

    // Easter egg: click the exhaust on the SVG race car
    const svg = document.querySelector('.racecar-svg');
    if (svg) {
        svg.addEventListener('click', function (e) {
            // rough click zone for the exhaust area (right side of SVG)
            const rect = svg.getBoundingClientRect();
            const relX = (e.clientX - rect.left) / rect.width;
            const relY = (e.clientY - rect.top) / rect.height;
            if (relX > 0.87 && relY > 0.82) {
                alert('💨 *brap brap brap*\n\ni-VTEC · 117hp · 145 Nm\n\n(it\'s enough, okay?)');
            }
        });
        svg.style.cursor = 'crosshair';
    }
});
