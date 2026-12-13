import { FilesetResolver, ImageSegmenter } from './runtime/vision_bundle.mjs';

const runtime = new URL('./runtime/wasm', import.meta.url).href;

globalThis.votingProSegmentPhoto = async (modelBytes, photoBytes) => {
  const files = await FilesetResolver.forVisionTasks(runtime);
  const segmenter = await ImageSegmenter.createFromOptions(files, {
    baseOptions: { modelAssetBuffer: modelBytes, delegate: 'CPU' },
    outputCategoryMask: false,
    outputConfidenceMasks: true,
  });

  try {
    const bitmap = await createImageBitmap(
      new Blob([photoBytes], { type: 'image/png' }),
    );
    try {
      const result = segmenter.segment(bitmap);
      try {
        const mask = result.confidenceMasks?.at(-1);
        if (!mask || mask.width !== bitmap.width || mask.height !== bitmap.height) {
          throw new Error('Unexpected portrait mask dimensions');
        }
        return mask.getAsFloat32Array().slice();
      } finally {
        result.close();
      }
    } finally {
      bitmap.close();
    }
  } finally {
    segmenter.close();
  }
};
