import { CalculateMetadataFunction, Composition, Folder } from "remotion";
import { Short } from "./Short";
import { shortSchema, type ShortProps } from "./schema";

// Each short is one file in the shorts folder. Add a new one here to see it.
import sampleFirstThrow from "../shorts/00-sample-first-throw.json";
import luck9989 from "../shorts/01-9989x-luck.json";
import galaxyPlant from "../shorts/02-galaxy-plant.json";

// The video is as long as the "seconds" number in the short's file.
const fromSeconds: CalculateMetadataFunction<ShortProps> = ({ props }) => ({
  durationInFrames: Math.round(props.seconds * 30),
});

export const RemotionRoot: React.FC = () => {
  return (
    <Folder name="Shorts">
      <Composition
        id="sample-first-throw"
        component={Short}
        schema={shortSchema}
        defaultProps={sampleFirstThrow as ShortProps}
        calculateMetadata={fromSeconds}
        durationInFrames={300}
        fps={30}
        width={1080}
        height={1920}
      />
      <Composition
        id="01-9989x-luck"
        component={Short}
        schema={shortSchema}
        defaultProps={luck9989 as ShortProps}
        calculateMetadata={fromSeconds}
        durationInFrames={300}
        fps={30}
        width={1080}
        height={1920}
      />
      <Composition
        id="02-galaxy-plant"
        component={Short}
        schema={shortSchema}
        defaultProps={galaxyPlant as ShortProps}
        calculateMetadata={fromSeconds}
        durationInFrames={300}
        fps={30}
        width={1080}
        height={1920}
      />
    </Folder>
  );
};
