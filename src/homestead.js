// Dimensions in metres. Local +Z is the front of each building.
const pi = Math.PI;
const walnut = '#633922', bark = '#492b20', chestnut = '#89502c';
const oak = '#ae6833', honey = '#d58b41', straw = '#ffd674';
const chalk = '#fff0c9', plaster = '#f6d9a1', soot = '#3b3030';
const teal = '#197677', pine = '#134d54', verdigris = '#339d92';
const stone = ['#a39687', '#b5a593', '#978b80', '#cab69b', '#a89989'];
const roof = ['#168787', '#188386', '#248e89', '#218c8f', '#1e9391', '#1a8384'];
const tile = ['#b4442c', '#c74d32', '#d85a33', '#b54328', '#d7532b', '#cc482d'];
const wood = [oak, '#bc7136', '#b16731', '#c87d3d', '#b36c33'];
const golden = ['#ffd566', '#ffeb94', '#ffbd47', '#ffdc74'];

// Build a facade in its own coordinates, so trim stays flush with a turned wall.
function face(b, angle, cx = 0, cz = 0) {
  const c = Math.cos(angle), s = Math.sin(angle);
  return (x, y, z, w, h, d, color, tilt = 0) =>
    b(cx + c*x + s*z, y, cz + c*z - s*x, w, h, d, color, tilt, angle);
}

function casement(b, x, y, z, shutters, flowers) {
  b(x, y, z+.035, 1, 1.14, .12, walnut);
  b(x, y, z+.108, .85, .99, .065, '#874726');
  for (let i = 0; i < 4; i++) {
    b(x + (i%2 ? .196 : -.196), y + (i < 2 ? .232 : -.232), z+.146,
      .329, .4, .044, golden[i]);
  }
  b(x, y+.613, z+.1, 1.16, .125, .235, chestnut);
  b(x, y+.663, z+.105, 1.21, .055, .249, honey);
  b(x, y-.62, z+.125, 1.19, .13, .31, oak);
  if (shutters) for (const s of [-1, 1]) {
    const a = x + s*.688;
    b(a, y, z+.05, .344, 1.07, .1, pine);
    for (const t of [-1, 1]) {
      b(a + t*.079, y, z+.109, .147, 1.013, .046, t*s > 0 ? teal : verdigris);
      b(a, y + t*.365, z+.15, .35, .09, .062, '#145d61');
    }
  }
  if (flowers) {
    b(x, y-.595, z+.259, 1.21, .218, .36, chestnut);
    b(x, y-.51, z+.262, 1.3, .08, .404, honey);
    b(x, y-.459, z+.247, 1.15, .059, .326, '#366632');
    for (let i = 0; i < 7; i++) {
      const u = x + (i-3)*.165, v = y-.348 + ((3*i)%5)*.023;
      b(u, v-.057, z+.318, .193, .15, .201, i%2 ? '#6ea937' : '#448631', (i-3)*.12);
      b(u, v+.039, z+.334 + i%2*.052, .127, .117, .134,
        ['#f56757', '#ffdc59', '#fff3c2', '#f44840', '#ef864a'][i%5]);
    }
  }
}

function oakDoor(b, z, floor, color) {
  const y = floor + .88;
  b(0, y, z+.034, 1.345, 1.85, .16, walnut);
  b(0, y+.966, z+.106, 1.527, .177, .224, chestnut);
  b(0, y+.874, z+.106, 1.4, .088, .264, honey);
  b(0, y-.04, z+.12, 1.108, 1.763, .063, bark);
  for (let i = -2; i <= 2; i++) {
    b(.207*i, y-.047, z+.155, .197, 1.694, .061, color || wood[i+2]);
  }
  for (const s of [-1,1]) {
    b(s*.6, y, z+.12, .103, 1.774, .125, chestnut);
    b(0, y-.473+s*.294, z+.202, 1.059, .092, .086, color ? pine : chestnut);
    b(-.423, y-.473+s*.294, z+.257, .216, .069, .036, soot);
  }
  b(0, y+.335, z+.201, .764, .626, .086, walnut);
  for (let i=0; i<4; i++) {
    b(i%2 ? .161 : -.161, y+(i<2 ? .46 : .201), z+.253, .272, .212, .047, golden[i]);
  }
  b(.372, y-.063, z+.229, .127, .222, .058, bark);
  b(.372, y-.038, z+.303, .114, .115, .114, '#ffc551');
}

function hangingLight(b, x, y, z) {
  b(x, y+.226, z, .056, .195, .056, soot);
  b(x, y, z, .202, .271, .202, '#ffda65');
  b(x, y, z, .208, .19, .208, '#fff7a5');
  for (const s of [-1, 1]) b(x, y+s*.156, z, .248, .06, .248, bark);
  b(x, y+.205, z, .156, .055, .156, oak);
}

export function cottage(b) {
  // Rubble foundation and limewashed oak frame.
  b(0, .194, 0, 5.19, .395, 3.749, '#77675c');
  for (let k=0; k<4; k++) {
    const f = face(b, k*pi/2), n = k%2 ? 7 : 10;
    const span = k%2 ? 3.728 : 5.327, z = k%2 ? 2.583 : 1.868;
    for (let i=0; i<n; i++) f((i+.5-n/2)*span/n, .202, z, span/n-.016, .368, .165, stone[(i*3+k)%5]);
  }
  b(0, 1.552, 0, 5.06, 2.426, 3.62, chalk);
  b(0, .446, 0, 5.26, .145, 3.805, chestnut);
  b(0, 2.616, 0, 5.421, .222, 3.914, walnut);
  b(0, 2.731, 0, 5.568, .071, 3.953, honey);
  for (const s of [-1,1]) {
    for (const t of [-1,1]) {
      b(s*2.501, 1.53, t*1.781, .194, 2.18, .21, chestnut);
      b(s*2.501, .589, t*1.781, .26, .22, .286, walnut);
      b(s*.751, 1.53, t*1.812, .143, 2.18, .152, chestnut);
      b(s*2.351, 2.373, t*1.923, .105, .504, .086, walnut, -s*.736);
    }
    casement(b, s*1.62, 1.505, 1.81, true, true);
    const side = face(b, s*pi/2);
    casement(side, 0, 1.518, 2.53, true, s===1);
    for (const t of [-1,1]) {
      side(t*1.325, 1.496, 2.534, .128, 2.185, .11, chestnut);
      side(t*1.077, 2.274, 2.577, .118, .717, .131, chestnut, -t*.783);
    }
    casement(face(b, pi), s*1.62, 1.505, 1.81, false, false);
  }

  // Infill and exposed posts between the two stair-stepped gable fascias.
  for (let i=0; i<11; i++) {
    b(0, 2.82+i*.205, 0, 5.075-i*.461, .206, 3.613, i%3 ? chalk : '#ffedc4');
  }
  for (const s of [-1,1]) {
    const f = face(b, s===1 ? 0 : pi);
    f(0, 3.819, 1.849, .166, 2.268, .13, chestnut);
    for (const t of [-1,1]) {
      f(t*.747, 3.48, 1.837, .12, 1.53, .129, chestnut);
      f(t*1.52, 3.11, 1.831, .125, 1.105, .129, chestnut, -.796*t);
      f(t*.397, 3.153, 1.846, .102, .887, .127, chestnut, -.776*t);
    }
    f(0, 3.91, 1.866, 2.151, .115, .142, chestnut);
    f(0, 3.605, 1.928, 1.076, .993, .144, walnut);
    f(0, 3.605, 1.934, 1.33, .657, .141, walnut);
    f(0, 3.605, 1.994, 1.079, .61, .1, '#ffc449');
    f(0, 3.605, 1.998, .863, .804, .1, '#ffea89');
    f(0, 3.605, 2.059, .089, .86, .082, chestnut);
    f(0, 3.605, 2.063, 1.104, .084, .083, chestnut);
    f(0, 3.064, 1.975, 1.302, .123, .313, oak);
  }

  // Overlapping glazed shingles. Alternate courses end with a half tile.
  for (let row=0; row<12; row++) {
    const h = 2.621 + row*.209;
    for (const s of [-1,1]) {
      const x = s*(2.853-row*.248);
      b(x, h-.046, 0, .353, .264, 4.394, walnut);
      b(x, h-.066, 2.207, .334, .225, .153, chestnut);
      b(x, h-.131, 2.27, .312, .084, .088, honey);
      b(x+s*.026, h+.052, 0, .387, .164, 4.548, pine);
      const n = row%2 ? 8 : 7;
      for (let i=0; i<n; i++) {
        const a = Math.max(0, i-(row%2)*.5), q = Math.min(7, a+(row%2 && i===0 ? .5:1));
        const v = (7*row+3*i+i*i+(s+1))%roof.length;
        b(x+s*.042, h+.171+(v%3)*.006, ((a+q)/2 - 3.5)*.658,
          .393, .177, (q-a)*.658-.009, roof[v]);
      }
      b(x+s*.211, h+.129, .009, .069, .038, 4.581, '#43afa1');
    }
  }
  b(0, 5.07, 0, .411, .179, 4.689, pine);
  for (let i=-4; i<=4; i++) {
    b(0, 5.175, i*.522, .398, .182, .506, i%2 ? '#26988e' : '#30a397');
  }
  for (const s of [-1,1]) b(0, 5.145, s*2.351, .287, .243, .097, honey);

  // Weathered stone flue on the west slope.
  b(-1.86, 4.039, -.7, .666, 1.908, .696, '#9d8270');
  for (let i=0; i<6; i++) {
    for (const s of [-1,1]) {
      const a = i%2 ? .059 : -.059;
      b(-1.86+s*.167+a, 3.479+i*.26, -.7, .323-2*s*a, .243, .734, stone[(i*3+s+2)%5]);
    }
  }
  b(-1.86, 4.963, -.7, .809, .174, .823, '#775241');
  b(-1.86, 5.091, -.7, .851, .139, .861, '#ba7451');
  b(-1.86, 5.167, -.7, .535, .017, .556, bark);

  oakDoor(b, 1.81, .295);
  b(0, .073, 2.172, 2.311, .146, .645, '#978479');
  b(0, .174, 2.118, 2.087, .202, .566, walnut);
  for (let i=-3; i<=3; i++) b(i*.299, .278, 2.109, .292, .067, .549, wood[(i+4)%5]);
  for (const s of [-1,1]) {
    b(s*.929, 1.336, 2.178, .134, 2.107, .144, oak);
    b(s*.929, .437, 2.178, .193, .271, .191, walnut);
    b(s*.929, 2.241, 2.15, .214, .164, .214, chestnut);
  }
  b(0, 2.339, 2.172, 2.333, .142, .222, walnut);
  for (let i=0; i<3; i++) {
    b(0, 2.555-i*.069, 1.977+i*.211, 2.423, .145, .257, [pine, teal, verdigris][i]);
  }
  b(0, 2.358, 2.49, 2.417, .067, .083, pine);
  hangingLight(b, -.932, 1.823, 2.36);
  b(-.932, 2.126, 2.267, .102, .081, .348, walnut);
}

// Four radial planks fill an octagon. The apothem is the distance to each flat.
const corner = Math.SQRT2 - 1;
function octagon(b, y, r, h, material) {
  for (let i=0; i<4; i++) b(0, y, 0, 2*r*corner, h-i*.001, 2*r, material, 0, i*pi/4);
}
function eightSides(b, draw) {
  for (let i=0; i<8; i++) draw(face(b, i*pi/4), i);
}

export function mill(b) {
  octagon(b, .416, 1.813, .831, '#796858');
  eightSides(b, (f, i) => {
    for (let j=0; j<3; j++) {
      const n = j%2 ? 3 : 4, width = 1.53/n;
      for (let k=0; k<n; k++) {
        f((k+.5-n/2)*width, .144+.272*j, 1.817, width-.011, .254, .126, stone[(2*k+i+j*4)%5]);
      }
    }
  });
  octagon(b, .853, 1.899, .144, '#c5ac8e');
  // Timber uprights follow the stepped taper of the plaster walls.
  for (let j=0; j<5; j++) {
    const y = 1.358+.937*j, r = 1.73-.114*j;
    octagon(b, y, r, .939, ['#f5dfb4', '#ffefcc', '#ffeac0', '#fff1d0', '#ffedbf'][j]);
    eightSides(b, f => {
      f(-corner*r+.025, y, r-.017, .127, .956, .132, j<2 ? chestnut : oak);
    });
  }
  octagon(b, .98, 1.808, .148, walnut);
  octagon(b, 2.692, 1.673, .18, walnut);
  octagon(b, 2.804, 1.788, .118, honey);
  octagon(b, 4.672, 1.451, .119, chestnut);
  octagon(b, 5.384, 1.463, .215, walnut);

  // Windows on both floors, with timber lintels and projecting stone sills.
  eightSides(b, (f, i) => {
    for (const upper of [false,true]) {
      if ((!upper && i===0) || (upper && i%2===1)) continue;
      const y = upper ? 3.888 : 1.763, z = upper ? 1.491 : 1.738;
      f(0, y, z, .724, .978, .138, walnut);
      f(0, y+.492, z+.031, .804, .138, .193, oak);
      f(0, y-.489, z+.04, .879, .119, .263, '#b48357');
      for (let k=0; k<4; k++) {
        f(k%2 ? .149 : -.149, y+(k<2 ? .203 : -.203), z+.083, .23, .348, .05, golden[k]);
      }
    }
  });
  oakDoor(b, 1.815, .166, teal);
  b(0, .081, 2.05, 1.577, .166, .439, '#bcaa90');
  b(0, 2.146, 1.94, 1.73, .119, .501, '#963e27');
  b(0, 2.217, 1.816, 1.647, .126, .381, '#df5931');

  // Walkway stays behind the sail plane.
  octagon(b, 2.846, 2.014, .133, chestnut);
  octagon(b, 2.916, 2.043, .066, honey);
  eightSides(b, f => {
    f(0, 2.446, 1.808, .132, .732, .129, walnut);
    f(0, 2.738, 1.838, .159, .138, .522, chestnut);
    for (let k=0; k<4; k++) {
      f((k-2)*.411, 3.221, 1.982, .082, .592, .082, k===0 ? walnut : oak);
    }
    f(0, 3.187, 1.984, 1.666, .071, .07, chestnut);
    f(0, 3.535, 1.983, 1.682, .111, .128, walnut);
    f(0, 3.601, 1.983, 1.691, .037, .137, honey);
  });

  // Octagonal hipped roof with broad bands of terracotta shingles.
  octagon(b, 5.509, 1.728, .144, '#753325');
  octagon(b, 5.593, 1.812, .093, '#ff9854');
  for (let j=0; j<8; j++) {
    const y = 5.683+.169*j, r = 1.756-j*.206;
    octagon(b, y, r, .182, '#9b3424');
    eightSides(b, (f, i) => {
      const n = Math.max(1, Math.round(2*corner*r/.438)), w = 2*corner*r/n;
      for (let k=0; k<n; k++) {
        f((k+.5-n/2)*w, y+.031, r-.086, w-.006, .173, .274, tile[(i+j*3+k*2)%tile.length]);
      }
    });
  }
  octagon(b, 7.002, .313, .121, '#793b28');
  octagon(b, 7.103, .189, .146, '#b57b3d');
  b(0, 7.229, 0, .169, .158, .169, straw);

  // Fixed bearing and shaft. Rotor origin in the scene is (0, 5.1, 2.4).
  b(0, 5.1, 1.509, .823, .694, .626, walnut);
  b(0, 5.1, 1.879, .614, .638, .514, oak);
  b(0, 5.1, 2.18, .37, .37, .408, soot);
}

export function blades(b) {
  for (let i=0; i<4; i++) {
    const a=i*pi/2, c=Math.cos(a), s=Math.sin(a);
    const sail=(x,y,z,w,h,d,color) => b(c*x-s*y, s*x+c*y, z, w,h,d,color,a);
    sail(0, 2.165, 0, .185, 4.157, .175, walnut);
    sail(-.014, 2.291, .096, .139, 3.853, .066, oak);
    sail(-.066, 2.582, .126, .041, 3.26, .037, honey);
    sail(.799, 2.573, -.004, .091, 3.092, .095, chestnut);
    // A small open lattice at both ends of the stretched canvas.
    for (let j=0; j<6; j++) {
      sail(.426, 1.655+.332*j, -.045, .714, .337, .051, j%2 ? '#fff1c7' : '#fff6d9');
    }
    for (const x of [.309, .55]) sail(x, 2.582, -.001, .029, 3.013, .055, '#dba462');
    for (let j=0; j<=9; j++) {
      sail(.426, 1.081+.332*j, .054, .914, j%3 ? .051 : .072, .083, j%3 ? '#cb8945' : chestnut);
    }
    sail(0, .804, .061, .234, .142, .19, soot);
    sail(0, .804, .166, .092, .078, .032, straw);
    sail(0, 4.164, .057, .211, .124, .176, honey);
  }
  b(0, 0, .026, .661, .661, .322, walnut);
  b(0, 0, .112, .62, .62, .237, '#714027', pi/4);
  b(0, 0, .249, .522, .522, .131, '#ca8937');
  b(0, 0, .337, .352, .352, .106, '#ffe28c', pi/4);
  b(0, 0, .406, .198, .198, .094, '#fff4be');
}

function produceBox(b, x, y, z, crop) {
  const tint = [
    ['#e84d2f', '#bf2a22', '#ff6141', '#de3724'],
    ['#95be31', '#679e24', '#aace3f', '#7fa528'],
    ['#ff9e26', '#fa761a', '#ffc141', '#f3931a'],
    ['#773d75', '#673673', '#95528a', '#573567']
  ][crop];
  b(x, y, z, .729, .087, .634, walnut);
  for (const s of [-1,1]) {
    b(x+s*.347, y+.087, z, .048, .234, .642, oak);
    b(x, y+.093, z+s*.302, .704, .188, .049, honey);
    b(x+s*.296, y+.109, z+.329, .061, .213, .035, chestnut);
  }
  for (let i=0; i<4; i++) for (let j=0; j<3; j++) {
    const u = x+(i-1.5)*.15 + .013*(j%2);
    const v = y+.218+.027*((i+j*3)%3) + (i===1 || i===2 ? .024 : 0);
    const w = z+(j-1)*.161;
    b(u, v, w, .143, crop===3 ? .207 : .142, .15, tint[(i+j*3)%4], (i-j)*.079);
    if ((i+j)%2 || crop===3) b(u+.023, v+(crop===3 ? .116 : .083), w,
      .073, .043, .046, crop===1 ? '#365e23' : '#548833', .43);
  }
}

export function market(b) {
  const red = '#cd3831';
  // Four posts with knee braces, a slatted counter, and a rear shelf.
  for (const s of [-1,1]) {
    for (const t of [-1,1]) {
      b(s*1.57, 1.182, t*.938, .143, 2.364, .149, chestnut);
      b(s*1.57, .141, t*.938, .221, .282, .221, walnut);
      b(s*1.57, 2.191, t*.938, .189, .147, .193, honey);
      b(s*1.386, 2.081, t*.938, .096, .582, .128, oak, -s*pi/4);
    }
    b(s*1.574, 2.33, 0, .16, .16, 2.339, chestnut);
    b(s*1.574, 2.614, 0, .137, .513, .143, oak);
    b(0, 2.343, s*.985, 3.445, .153, .152, walnut);
    b(s*1.57, .77, -.23, .09, .115, 1.476, oak);
    hangingLight(b, s*1.535, 1.878, 1.123);
    b(s*1.535, 2.183, 1.047, .091, .085, .3, walnut);
  }
  b(0, .39, .672, 3.07, .774, .772, walnut);
  for (let i=-7; i<=7; i++) b(i*.202, .405, 1.067, .191, .712, .068, wood[(i+8)%5]);
  for (const y of [.104, .666]) b(0, y, 1.117, 3.166, .124, .088, chestnut);
  for (const s of [-1,1]) {
    b(s*1.274, .39, 1.162, .111, .648, .051, honey, -s*.688);
    b(s*.712, .388, 1.148, .102, .658, .069, walnut);
  }
  b(0, .796, .704, 3.434, .124, 1.016, '#d08a44');
  b(0, .855, 1.207, 3.463, .068, .084, '#efae5d');
  for (let i=0; i<4; i++) produceBox(b, (i-1.5)*.748, .891, .801, i);
  // Gold wheat spray painted on the central panel.
  b(0, .383, 1.141, .789, .424, .076, walnut);
  b(0, .383, 1.184, .709, .355, .045, pine);
  b(0, .376, 1.217, .029, .252, .025, straw);
  for (const s of [-1,1]) for (let i=0; i<3; i++) {
    b(s*(.154-.034*i), .306+.074*i, 1.218, .127, .05, .034, straw, -.55*s);
  }

  for (let j=0; j<2; j++) {
    const y=.826+j*.607;
    b(0, y, -.881, 3.122, .101, .476, oak);
    b(0, y+.05, -.65, 3.151, .062, .057, honey);
    for (let i=-4; i<=4; i++) {
      const x=i*.299, height=.217+((i+4)*2+j)%3*.042;
      const color=['#90332b', '#d35a28', '#873a58', '#e49a31', '#7c9c32'][(i+5+2*j)%5];
      b(x, y+.065+height/2, -.859, .194, height, .198, color);
      b(x, y+.151, -.75, .127, .084, .026, '#ffe4ab');
      b(x, y+.088+height, -.859, .171, .063, .176, '#ffdf9e');
    }
  }

  b(0, 2.852, 0, 3.551, .146, .16, walnut);
  for (let i=0; i<9; i++) {
    const x=(i-4)*.4, cream=i%2===1;
    const fabric=cream ? ['#fff1c6', '#ffedbd'] : ['#ea493a', '#e34231'];
    for (const s of [-1,1]) {
      for (let j=0; j<6; j++) {
        b(x, 3.026-.114*j, s*(j+.5)*.211, .4, .148, .211, fabric[j%2]);
      }
      b(x, 2.302, s*1.217, .399, .224, .12, cream ? '#f9db9e' : red);
      b(x, 2.178, s*1.218, .303, .102, .121, cream ? '#f9db9e' : red);
      b(x, 2.132, s*1.22, .187, .081, .123, cream ? '#f9db9e' : red);
      b(x, 2.356, s*1.281, .396, .043, .032, cream ? '#fff1c4' : '#ff7253');
    }
  }
}

export function fence(b) {
  // One left post per span so adjacent pieces share an upright.
  b(-.5, .468, 0, .169, .936, .169, oak);
  b(-.5, .927, 0, .199, .09, .194, honey);
  b(-.5, .985, 0, .132, .054, .132, '#edaf65');
  for (const y of [.341,.724]) {
    b(0, y, 0, 1, .144, .114, '#c78342');
    b(0, y+.073, 0, 1, .027, .116, '#e2a256');
    b(-.5, y, 0, .047, .046, .19, walnut);
  }
}

export function lamp(b) {
  b(0, .103, 0, .397, .206, .397, '#756257');
  b(0, .249, 0, .325, .121, .325, '#bba68a');
  b(0, .981, 0, .159, 1.451, .159, walnut);
  b(0, .485, 0, .225, .417, .225, '#573529');
  for (const y of [.322,.699,1.555]) b(0, y, 0, .24, .089, .24, '#ae673c');
  b(0, 1.686, 0, .314, .154, .314, '#58382a');
  b(0, 1.759, 0, .461, .082, .461, '#bd7442');
  b(0, 1.985, 0, .352, .396, .352, '#ffcd55');
  b(0, 1.989, 0, .357, .292, .357, '#ffec8b');
  b(0, 2.007, 0, .363, .159, .363, '#fff8bc');
  for (const s of [-1,1]) for (const t of [-1,1]) {
    b(s*.187, 1.998, t*.187, .038, .424, .038, '#78432a');
  }
  b(0, 2.202, 0, .538, .081, .538, '#80402c');
  b(0, 2.261, 0, .476, .081, .476, '#c26d40');
  b(0, 2.321, 0, .337, .085, .337, '#df834c');
  b(0, 2.389, 0, .203, .081, .203, '#b55f35');
  b(0, 2.453, 0, .09, .094, .09, straw);
}

export function bridge(b) {
  // Every deck board shares the y=0 walking plane.
  b(0, -.179, 0, 5.982, .139, 2.925, walnut);
  for (let i=0; i<21; i++) {
    const x=(i-10)*2/7;
    b(x, -.066, 0, 2/7-.012, .132, 3, ['#c37c42','#d18c4d','#c88445','#d79555','#c08247'][(i*3+Math.floor(i/4))%5]);
    for (const s of [-1,1]) b(x, -.006, s*1.101, .047, .014, .052, walnut);
  }
  for (const s of [-1,1]) {
    b(0, -.271, s*1.323, 6, .228, .252, bark);
    b(0, -.234, s*1.459, 6, .16, .058, chestnut);
    b(0, .598, s*1.327, 5.819, .147, .179, oak);
    b(0, .677, s*1.327, 5.828, .058, .187, honey);
    b(0, .162, s*1.327, 5.78, .106, .137, chestnut);
    for (let i=-2; i<=2; i++) {
      const x=1.423*i;
      b(x, .055, s*1.33, .205, 1.512, .216, chestnut);
      b(x, .731, s*1.33, .258, .144, .256, walnut);
      b(x, .82, s*1.33, .236, .081, .236, honey);
      b(x, .591, s*1.449, .083, .083, .041, soot);
      if (Math.abs(i)===2) b(x, -.454, s*1.296, .307, .828, .381, '#a08d7b');
      if (i<2) for (const t of [-1,1]) {
        b(x+.711+t*.307, .377, s*1.327, .1, .769, .101, '#b76a35', -t*1.027);
      }
    }
  }
}

export function sign(b) {
  b(-.062, .475, 0, .141, .95, .158, chestnut);
  b(-.062, .956, 0, .17, .088, .179, honey);
  b(0, .685, .091, 1.025, .381, .081, walnut);
  for (const s of [-1,1]) b(0, .685+s*.083, .108, .995, .156, .094, s>0 ? '#e8a656' : '#d68a44');
  b(-.072, .685, .163, .476, .077, .047, chalk);
  for (const s of [-1,1]) {
    b(.202, .685+s*.052, .171, .168, .074, .047, chalk, -s*.717);
    b(s*.427, .685, .169, .045, .044, .055, walnut);
  }
}
