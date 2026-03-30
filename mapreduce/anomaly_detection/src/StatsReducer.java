import java.io.IOException;
import org.apache.hadoop.io.DoubleWritable;
import org.apache.hadoop.io.NullWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Reducer;

public class StatsReducer extends Reducer<Text, DoubleWritable, NullWritable, Text> {

    @Override
    protected void reduce(Text key, Iterable<DoubleWritable> values, Context context)
        throws IOException, InterruptedException {
        double sum = 0.0;
        double sumOfSquares = 0.0;
        long count = 0;

        for (DoubleWritable val : values) {
            double amount = val.get();
            sum += amount;
            sumOfSquares += amount * amount;
            count++;
        }

        double mean = sum / count;
        double variance = (sumOfSquares / count) - (mean * mean);
        double stdDev = Math.sqrt(variance);

        Text result = new Text(mean + "," + stdDev + "," + count);
        context.write(NullWritable.get(), result);
    }
}
