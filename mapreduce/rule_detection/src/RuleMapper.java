import java.io.IOException;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.NullWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Mapper;

public class RuleMapper extends Mapper<LongWritable, Text, NullWritable, Text> {
    private static final double HIGH_AMOUNT_THRESHOLD = 5000.0;
    private Text outputValue = new Text();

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

            if (amount > HIGH_AMOUNT_THRESHOLD) {
                outputValue.set("HIGH_AMOUNT," + line);
                context.write(NullWritable.get(), outputValue);
            }
        } catch (NumberFormatException e) {
            return;
        }
    }
}
