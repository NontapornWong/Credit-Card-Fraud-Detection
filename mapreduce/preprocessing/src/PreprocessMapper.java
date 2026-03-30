import java.io.IOException;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.NullWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Mapper;

public class PreprocessMapper extends Mapper<LongWritable, Text, NullWritable, Text> {
    private Text outputValue = new Text();

    @Override
    protected void map(LongWritable key, Text value, Context context)
        throws IOException, InterruptedException {
            String line = value.toString();

            if (line.startsWith("\"Time\"") || line.startsWith("Time")){
                return;
            }

            String cleanedLine = line.replace("\"", "");

            outputValue.set(cleanedLine);
            context.write(NullWritable.get(), outputValue);
        }
}