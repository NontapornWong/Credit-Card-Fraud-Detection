import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import org.apache.hadoop.fs.FileSystem;
import org.apache.hadoop.fs.Path;
import org.apache.hadoop.fs.FileStatus;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.NullWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Mapper;

public class AnomalyMapper extends Mapper<LongWritable, Text, NullWritable, Text> {
    private static final double Z_THRESHOLD = 3.0;
    private double mean;
    private double stdDev;
    private Text outputValue = new Text();

    @Override
    protected void setup(Context context) throws IOException, InterruptedException {
        String statsPath = context.getConfiguration().get("stats.path");
        FileSystem fs = FileSystem.get(context.getConfiguration());

        FileStatus[] files = fs.listStatus(new Path(statsPath));
        for (FileStatus file : files) {
            if (file.getPath().getName().startsWith("part-")) {
                BufferedReader reader = new BufferedReader(
                    new InputStreamReader(fs.open(file.getPath())));
                String line = reader.readLine();
                if (line != null) {
                    String[] parts = line.split(",");
                    mean = Double.parseDouble(parts[0]);
                    stdDev = Double.parseDouble(parts[1]);
                }
                reader.close();
                break;
            }
        }
    }

    @Override
    protected void map(LongWritable key, Text value, Context context)
        throws IOException, InterruptedException {
        String line = value.toString();
        String[] fields = line.split(",");

        if (fields.length < 31) {
            return;
        }

        try {
            double amount = Double.parseDouble(fields[29].trim());
            double zScore = Math.abs((amount - mean) / stdDev);

            if (zScore > Z_THRESHOLD) {
                outputValue.set("ANOMALY,z=" + String.format("%.2f", zScore) + "," + line);
                context.write(NullWritable.get(), outputValue);
            }
        } catch (NumberFormatException e) {
            return;
        }
    }
}
