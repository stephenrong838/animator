// Cut one folded triangle, then repeat it in mirrored pairs around the center.

// Points give the distance from the center and the fraction across the triangle.
function cutPaper(notches) {
  const center = [[0.12, 0], [0.16, 0.48], [0.10, 1]];
  const tip = [[1, 0.15], [0.82, 0.60], [0.72, 1]];
  const hole = [[0.70, 0.38], [0.76, 0.52], [0.82, 0.38], [0.76, 0.24]];
  const inner = [];
  const outer = [];
  const guides = [center, tip];
  const scraps = [[...center, [0, 0]], [...tip, [1, 1]]];

  let spacing = 43 / (notches.length + 1);
  for (let i = 1; i < notches.length; i++) {
    spacing = Math.min(spacing, notches[i] - notches[i - 1]);
  }
  const width = spacing / 100 * 0.38;
  for (const position of notches) {
    const x = position / 100;
    const inside = [[x - width, 0], [x, 0.43], [x + width, 0]];
    const outside = [[x + width * 1.4, 1], [x, 0.62], [x - width * 0.6, 1]];
    inner.push(inside);
    outer.push(outside);
    guides.push(inside, outside);
    scraps.push(inside, outside);
  }
  guides.push([...hole, hole[0]]);
  scraps.push(hole);

  // Store the outline after each cut. Walk out along one edge and back
  // along the other so the notches become part of the outline.
  const panels = [];
  for (let count = 0; count <= guides.length; count++) {
    const completedNotches = Math.max(0, count - 2);
    const outline = [
      count > 0 ? center[0] : [0, 0],
      ...inner.slice(0, Math.ceil(completedNotches / 2)).flat(),
      [1, 0],
      ...(count >= 2 ? tip : [[1, 1]]),
      ...outer.slice(0, Math.floor(completedNotches / 2)).reverse().flat(),
      ...(count > 0 ? [center[2], center[1]] : []),
    ];
    panels.push(count === guides.length ? [outline, hole] : [outline]);
  }
  return { panels, guides, scraps };
}

function trace(ctx, points, project) {
  ctx.moveTo(...project(points[0]));
  for (let i = 1; i < points.length; i++) ctx.lineTo(...project(points[i]));
}

function drawPaper(ctx, panel, project, color) {
  ctx.beginPath();
  for (const outline of panel) {
    trace(ctx, outline, project);
    ctx.closePath();
  }
  ctx.fillStyle = color;
  ctx.fill("evenodd");
  ctx.strokeStyle = "#a2bbd4";
  ctx.lineWidth = 1.3;
  ctx.stroke();
}

function progress(time, start, end) {
  return Math.max(0, Math.min(1, (time - start) / (end - start)));
}

export function makePaperSnowflake(arms, radius, notches) {
  const { panels, guides, scraps } = cutPaper(notches);
  const halfAngle = Math.PI / arms;
  const length = radius * Math.cos(halfAngle);
  const width = radius * Math.sin(halfAngle);

  return (ctx, time) => {
    // During cutting, the spread stays at zero and all the panels stack up.
    const spread = 1 - progress(time, 0.06, 0.30) + progress(time, 0.69, 0.96);
    const cutTime = (time - 0.34) / 0.30 * guides.length;
    const count = Math.max(0, Math.min(guides.length, Math.floor(cutTime)));
    const panel = panels[count];
    const tilt = -Math.PI / 2 - (1 - spread) * halfAngle / 2;
    const shift = (1 - spread) ** 2 * length * 0.43;

    function project(angle, side, offset = 0) {
      const cos = Math.cos(angle);
      const sin = Math.sin(angle);
      return ([distance, across]) => {
        const x = distance * length;
        const y = distance * across * width * side;
        return [x * cos - y * sin + offset, x * sin + y * cos + shift + offset];
      };
    }

    ctx.save();
    if (spread > 0) {
      for (let arm = arms - 1; arm >= 0; arm--) {
        const angle = tilt + 2 * halfAngle * arm * spread;
        drawPaper(ctx, panel, project(angle, 1 - 2 * spread), "#d9ecfa");
        drawPaper(ctx, panel, project(angle, 1), "#eff8ff");
      }
    } else {
      const front = project(tilt, 1);
      drawPaper(ctx, panel, project(tilt, 1, 6), "#819bb7");
      drawPaper(ctx, panel, front, "#eff8ff");

      const fall = progress(cutTime - count, 0, 0.65);
      if (count > 0 && fall < 1) {
        ctx.beginPath();
        trace(ctx, scraps[count - 1], (point) => {
          const [x, y] = front(point);
          return [x, y + fall * 80];
        });
        ctx.closePath();
        ctx.fillStyle = "#bfd9ee";
        ctx.globalAlpha = 1 - fall;
        ctx.fill();
        ctx.globalAlpha = 1;
      }

      if (cutTime >= 0 && count < guides.length) {
        ctx.beginPath();
        trace(ctx, guides[count], front);
        ctx.strokeStyle = "#375e85";
        ctx.lineWidth = 3.5;
        ctx.setLineDash([7, 5]);
        ctx.stroke();
      }
    }
    ctx.restore();
  };
}
